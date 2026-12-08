---
name: release-conventions
description: "How a project's Release is cut and shipped, as a container image or a GitHub Release asset. Use before a version bump, a tag, a push meant to release, a deploy, placing the tag script, or when a Release run goes red."
---

# Release conventions

Everything that ships is a Release, named by a Release tag, so a one-line fix that must ship is a patch Version. A push of plain work ships nothing: in the container shape it builds and pushes the image the next Release will name; in the GitHub Release shape it runs the checks and the tag's run builds the asset. The Bump is the same for every shape; who makes the tag, what its run does, and how the Release reaches its users is the project's release shape (its section below). Bytes cross a job or workflow boundary as a workflow artifact, never through a CI cache: a cache is a hint, an artifact is the bytes.

## The cut

1. **The Bump is a commit of its own.** It changes the Version and nothing else, never inside an issue's commit. For Rust, the lock is rewritten with the Bump (`rust-conventions`, Versions). `/release` does this step and the shape's part of the next.
2. **The tag `vX.Y.Z`.** In the container shape CI makes it: main's run, once green, tags the commit whose manifest carries an untagged Version (its section below). In the GitHub Release shape the operator makes it with `scripts/release-tag.sh` on the Bump, which must then be the head of the push ([tag-script.md](tag-script.md)).
3. **The push.** `git push` in the container shape; `git push --follow-tags` in the GitHub Release shape, carrying main and the tag in one push. The push is the operator's when the working copy cannot push; print the line and stop.

## Versions

`X.Y.Z`, read as Cargo reads semantic versioning below 1.0: the leftmost non-zero number is the major, so a `0.x` minor is a breaking Release and a `0.x` patch is a compatible one. What counts as breaking is the project's to define: in its Deploy section for the container shape, otherwise in its README or AGENTS.md (a retired config key, a one-way schema change, a path the unit names, a changed wire format are the usual candidates); 1.0.0 is the operator's call.

A **Release candidate** is a Release to try first: the same steps with `X.Y.Z-rc.N` in the manifest, kept out of the way of the plain Release by the shape. A second try is `-rc.2`; the Release it is named for is a last Bump to `X.Y.Z`, a fresh build of the same code.

## Container shape

Placed by `/setup-container-releases`: a server pulls an image by its Version (ADR 0006 for the build, ADR 0007 for the cut).

- Every push to main builds the release binaries on the runner (`scripts/release-build.sh`), hands them to the image job as a workflow artifact, builds the image, runs the project's smoke test where it has one, and pushes the image to the registry as `:<short hash>`. The shipping jobs' runner pin follows the Dockerfile's base; its comment has the rule.
- **The tag is the record of a Release that happened.** The release job runs in the same workflow after the image job, on a push to main only: it reads the Version from the manifest and, when no `v<Version>` tag exists, makes the annotated tag on the commit and pushes it, gives the commit's image the `:X.Y.Z` tag (the same digest, no pull), and `:latest` unless it is a candidate. A Version already tagged means a plain push: the job tags nothing and the run ends with the image pushed as its hash. Git's tag list is therefore exactly the Release list, and nothing waits on another run.
- A candidate's image is `:X.Y.Z-rc.N` and never `:latest`, so only a deploy that names it pulls it; it is for a change to the image itself.
- **Deploy names the Version:** `deploy-<project>.sh X.Y.Z` on the server. A deploy made before the release job has tagged the image fails instead of running the previous Release; `:latest` is the last *finished* release job, not the last push, so check the job before a deploy with no Version.
- The registry keeps the newest few Releases, one candidate and a few unreleased images (hash-tagged, pushed by main); `scripts/prune-images.sh` owns the counts, reads the Release list from git's tags, and runs at the end of the release job. A rollback reaches for a kept Release by name.
- Before an upgrade that retires a config key, remove the key from the server's config first when the program rejects unknown keys: only the new program reads the file, and a retired key kills it on start. The Deploy section lists what each Release retired.
- Every deployed program logs its build (`<project> X.Y.Z+<short hash>`) as its first line, so the running Version is one log line away.

When the run that carries a Bump goes red:

- **A check or the build failed:** no tag was made and nothing shipped. Land the fix above the Bump and push; the Version is still untagged, so the fix's green run cuts the Release. A `--locked` release build that refuses the lock is this case: the Bump did not rewrite the lock, and the fix is the lock committed on its own.
- **A cause outside the code** (the runner's disk, a package missing from CI's list): rerun the red job; the run goes green and tags.
- **The release job itself failed** after the image was pushed (the tag push refused, the registry refused the retag): rerun the job; it is idempotent: an existing tag is not made again, and the tagged commit's image is named by Version whenever the registry has no `:X.Y.Z` yet, so a run that tagged but did not name is repaired by its rerun or by the next push.

## GitHub Release shape

A workflow builds the Release asset (a firmware image, a binary) from a pushed Release tag and attaches it to a GitHub Release; users install it from there by hand.

- The Bump is the last commit before the push, so the tag the script puts on it is the head of the push; nothing lands between the Bump and the push.
- The tag's run builds on its own; nothing waits for main's run, so check main's run is green too before announcing the Release.
- A candidate's tag carries a hyphen, which the workflow publishes as a GitHub pre-release, installed by hand to try a change before the Release.
- There is nothing to deploy; the hand-over is the Release page.

When the tag's run goes red: a cause in the code is fixed above the Bump and shipped as a new Version (the next patch, or the next `-rc.N`); a cause outside the code (the runner, a cache, a download) is a rerun of the tag's run.
