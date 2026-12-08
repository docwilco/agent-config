---
name: release
description: "Cut a Release: the Bump through the hook, the Release tag on it where the operator makes it, and the push line to run. Takes the new Version, or minor/patch."
disable-model-invocation: true
---

# Cut a Release

The rule is `release-conventions`; invoke it first. This skill performs step 1 of its cut, step 2 where the shape has the operator make the tag, and prints step 3.

## 1. Preconditions

- The tree is clean and HEAD is on main (`git status --short` empty, `git symbolic-ref --short HEAD` is `main`). Otherwise stop and say what is in the way; a Release with pending work is not cut around it.
- The batch is complete: ask when the last commit is minutes old. In the GitHub Release shape nothing may land after the Bump, since the tag goes on the head of the push.
- The new Version: the argument, or from `minor`/`patch` and the current Version (the manifest's; `X.Y.Z-rc.N` for a candidate). A minor below 1.0 means a Release that breaks something its users have set up, per the project's definition of breaking (`release-conventions`, Versions).
- The release shape, for the hand-over: the container shape when `/setup-container-releases` placed it (a Deploy section, `scripts/deploy-*.sh`); the GitHub Release shape when a workflow publishes a GitHub Release on a pushed tag; otherwise none, and the hand-over is the push line alone.
- In the GitHub Release shape, `scripts/release-tag.sh` exists. When it does not, place it now, before the Bump, per `release-conventions`' tag-script.md. The container shape has no tag script.

**Done when:** the tree is clean on main, the Version and the shape are known, and, in the GitHub Release shape, the tag script is committed.

## 2. The Bump

- Edit the Version in the manifest (Rust: `[workspace.package] version` or `[package] version`).
- Let the tooling rewrite the lock (Rust: `cargo update --workspace`, then confirm `git status --short` lists `M Cargo.lock`; a Bump whose lock did not change is refused by a `--locked` release build, and by the tag script where there is one).
- Stage the manifest and the lock by path, nothing else. Commit through the hook: a hook from `setup-rust` sees the Bump and runs only `cargo metadata --locked`, seconds, in the foreground; any other runs the full checks, in the background per `checkpoint`. The message has the shape `chore: bump the Version to X.Y.Z, manifest and lock together: <minor or patch, and why>; it carries <the batch, by issue>`.

**Done when:** the commit is on main and its diff touches the manifest and the lock only.

## 3. The tag

Container shape: nothing here; CI makes the tag on the green run. GitHub Release shape: run `scripts/release-tag.sh`. It puts `vX.Y.Z` on the Bump or refuses with the reason; a refusal is reported, never worked around.

**Done when:** the shape is the container one, or the tag is on the Bump, or the refusal is reported.

## 4. Hand over

Print the push line and what follows it per the shape's section in `release-conventions`: the container shape, `git push`, whose run builds and pushes the image, makes the tag, names the image, and then the deploy by Version; the GitHub Release shape, `git push --follow-tags`, whose tag's run builds the Release asset. Do not push.

**Done when:** the operator has the push line, and in the GitHub Release shape the tag exists locally on the Bump.
