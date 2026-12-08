---
name: setup-container-releases
description: "Set up a server project's release shape: the image built and pushed on every push to main from the runner's release build, the Release cut by that run when the Version is untagged, a runtime-only Dockerfile, the build, prune and deploy scripts, a systemd unit, and the Deploy section. Idempotent; re-run to resume."
disable-model-invocation: true
---

# Container releases

Give a server project one way to ship: a push to main runs the checks, builds the release binaries on the runner, hands them to an image job as a workflow artifact, builds the runtime-only image, runs the project's smoke test where it has one, and pushes the image to the registry as its short hash; the same run's release job, when the manifest's Version has no `vX.Y.Z` tag yet, makes the tag, names that image by Version and prunes the registry from git's tags; the server pulls the named Version (ADR 0006 for the build, ADR 0007 for the cut). The day-to-day rule lives in `release-conventions`; this skill only places files. It expects a CI workflow with the checks already there (`/setup-rust` or its equivalent for another language).

## 1. Explore

Read before asking:

- `.github/workflows/ci.yml`: present? job names? already has `release`? `.github/actions/cargo-cached/action.yml` present? The Rust fills use it; absent on a Rust repo means `/setup-rust` has not run, which goes first.
- `Dockerfile`, `.dockerignore`, `deploy/`, `scripts/release-build.sh`, `scripts/prune-images.sh`, `scripts/deploy-*.sh`; a `scripts/release-tag.sh` from the earlier shape is removed, since the release job makes the tag
- a smoke test for the image (a script that runs it once against what it needs), which goes into the image job where its comment says
- the project name: the repo directory's basename in snake_case, and the main package or binary
- the language: a `Cargo.toml` means the Rust fills in [templates/rust-fills.md](templates/rust-fills.md); anything else means the slots are asked
- `git remote -v`: the registry is `ghcr.io/<owner>/<repo>` from the GitHub remote

**Done when:** each file of the table in step 3 is known to exist or not, and every slot has a value or an open question.

## 2. Slots

Every template carries markers, `__NAME__`, that the project or its language decides. The Rust fills are in [templates/rust-fills.md](templates/rust-fills.md); for another language, ask.

| Slot | Meaning |
| --- | --- |
| `__PROJECT__` | the project name: the unit, the container, the data and etc directories, the deploy script's name, the user in the image |
| `__PROJECT_UPPER__` | the same upper-cased, for environment variables (`MY_TOOL_IMAGE`) |
| `__REGISTRY__` | the image name, `ghcr.io/<owner>/<repo>` |
| `__MAIN_BINARY__` | the binary tini starts |
| `__BUILD_STEPS__` | the release-build job's toolchain and cache steps, an indented list replacing the marker line; the build itself is `scripts/release-build.sh` |
| `__BUILD_COMMAND__`, `__BUILD_ENV__`, `__BUILD_STAMP__` | the release build script's command, its environment line (or an empty line) and the build-stamp variable the executable logs |
| `__COPY__` | what the Dockerfile copies into the versioned directory, and what `.dockerignore` lets into the context |
| `__COPY_EXCLUDE__` | a `.dockerignore` line for what sits beside the binaries and is not one, or an empty line |
| `__ARTIFACT_PATH__` | what the release-build job uploads, as upload-artifact's `path` takes it: `__COPY__` and the exclusion |
| `__KEEP_RELEASES__`, `__KEEP_CANDIDATES__`, `__KEEP_UNRELEASED__` | how many images the prune keeps: 3 Releases, 1 candidate and 5 unreleased (hash-only, pushed by main) unless told otherwise |
| `__CHECK_JOBS__` | the workflow's check jobs, comma-separated (`fmt, clippy, test`), which the release job needs: the image job's chain reaches release-build alone, and a Release is cut only behind green checks |
| `__VERSION_READ__` | a command printing the Version from the checked-out tree, the release job's; the Rust fill is in `release-conventions`' [tag-script.md](../release-conventions/tag-script.md) |
| `__RUN_FLAGS__` | the docker run flags beyond the data and etc mounts: one `-e NAME` per secret in the env file, capabilities, ports; the same text in the unit and the deploy script |

The Rust fills are in [templates/rust-fills.md](templates/rust-fills.md): the build steps and what the image copies.

## 3. Scaffold

Place each of these unless it exists with the same purpose; when a file exists, update it in place.

| Target | Source |
| --- | --- |
| `.github/workflows/ci.yml` (edited) | everything from the first job comment down (the `release-build` job's) in [templates/release-jobs.yml](templates/release-jobs.yml) is appended (the header is instructions, not copied); an earlier shape's `on: tags:` block, `release-tag` job and `if: github.ref_type != 'tag'` guards go; the project's smoke step goes into the image job where its comment says |
| `Dockerfile` | [templates/Dockerfile](templates/Dockerfile) |
| `.dockerignore` | [templates/dockerignore](templates/dockerignore) |
| `scripts/release-build.sh` (executable) | [templates/release-build.sh](templates/release-build.sh): the one spelling of the release build, run by the release-build job and by a dev box before `docker build` |
| `scripts/prune-images.sh` (executable) | [templates/prune-images.sh](templates/prune-images.sh): owns the three counts, reads the Release list from git's tags and runs the filter; the release job calls it |
| `scripts/deploy-__PROJECT__.sh` (executable) | [templates/deploy.sh](templates/deploy.sh); the name carries the project because the script is copied to the server and run outside the repo |
| `scripts/activate.sh` (executable) | [templates/activate.sh](templates/activate.sh) |
| `scripts/prune-images.jq` | [templates/prune-images.jq](templates/prune-images.jq) |
| `deploy/__PROJECT__.service` | [templates/project.service](templates/project.service) |
| `deploy/__PROJECT__.env.example` | [templates/project.env.example](templates/project.env.example) |
| `AGENTS.md` (or `CLAUDE.md` if that is the one that exists) | a `## Deploy` section from [templates/agents-deploy-section.md](templates/agents-deploy-section.md) |

A marker is a fill site and nothing else, so every template's comments name the slots in prose; a fill may therefore replace markers file-wide.

Then: the CI Test job's apt line, the Dockerfile's apt layer and the dev-box setup list the same programs; make them agree now. A job whose output the Dockerfile also copies (a web build into `web/dist`) uploads it the way release-build uploads the binaries (`retention-days: 3`) and the image job downloads it before `docker build`, with the Dockerfile's `COPY` and `.dockerignore` naming the path.

**Done when:** every row is in place with no marker left (`grep -rn '__[A-Z_]*__' Dockerfile .dockerignore scripts deploy .github AGENTS.md` prints nothing), the scripts are executable, `bash -n` passes on each, and the workflow parses.

## 4. Prove the shape

Commit the scaffold through the hook. The push of that commit proves the image job: its log shows the download, no toolchain, the build, the smoke step if any, and `pushed <registry>@sha256:…`; the release job of the same run prints `already tagged` for the Version as it stands, which proves the Version read. The first real Release proves the rest; walk it with `release-conventions`, and the first image is worth a Release candidate (`-rc.1`) pulled by hand before the Release that moves `:latest`: its release job's `named …@sha256:… as X.Y.Z-rc.1` line carries the digest the image job printed, and `git ls-remote --tags origin` shows the tag it made.

**Done when:** the scaffold is committed through the hook, and the push's run printed the image job's `pushed` line and the release job's `already tagged` line.

## 5. Report

Summarise what was placed, the slot values, and what the first Release will need from the operator: the server's unit install (`/etc/systemd/system/`), the env file with its secrets, the data directory owned by the image's uid, and the deploy script copied over.
