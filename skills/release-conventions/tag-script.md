# The tag script

[templates/release-tag.sh](templates/release-tag.sh) is the one source of `scripts/release-tag.sh` for the GitHub Release shape, where the operator makes the tag; `/release` places it from here. The container shape has no tag script: its release job makes the tag on a green run of main (ADR 0007).

## Slots

| Slot | Meaning |
| --- | --- |
| `__PROJECT__` | the project name, in the tag's message: the repo directory's basename in snake_case |
| `__VERSION_READ__` | a command printing the Version from the checked-out tree |
| `__PARENT_VERSION_READ__` | a command printing the parent commit's Version from its manifest as committed |
| `__LOCK_GUARD__` | a check that the committed lock file carries the Version, or an empty line |

For a language without fills below, ask.

## Placing it

1. Fill every slot and write `scripts/release-tag.sh`, executable; `bash -n` passes and `grep -n '__[A-Z_]*__'` prints nothing.
2. Commit it through the hook on its own, before any Bump.
3. Run it on that commit: it must refuse with "HEAD is not the bump commit", which proves the Version read and the parent read (the script's own commit leaves the Version as its parent had it). Run before the commit, it refuses the dirty tree instead and proves nothing.

**Done when:** the script is committed and its run printed that refusal.

## The Rust fills

For a Rust project (a `Cargo.toml` at the root); `my_tool` stands for the executable package, or the package whose Version the Release carries.

`__VERSION_READ__`, with `my_tool` the executable package:

```sh
cargo metadata --no-deps --format-version 1 | jq -r '.packages[] | select(.name == "my_tool") | .version'
```

`__PARENT_VERSION_READ__`, for a workspace (a single package reads `[package]` instead of `[workspace.package]`):

```sh
git show 'HEAD^:Cargo.toml' 2>/dev/null | sed -n '/^\[workspace\.package\]/,/^\[/s/^version = "\(.*\)"$/\1/p'
```

`__LOCK_GUARD__`: a `--locked` release build (the container shape's image job is one) refuses a lock that still records the old Version for the workspace's own packages, which a bump that did not rewrite the lock leaves behind, and nothing before the push notices; this does.

```sh
# The lock file as committed: a --locked release build reads it.
lock_version() {
  awk '/^\[\[package\]\]/ { in_main = 0 }
       /^name = "my_tool"$/ { in_main = 1 }
       in_main && /^version = / { sub(/^version = "/, ""); sub(/"$/, ""); print; exit }'
}
locked="$(git show 'HEAD:Cargo.lock' 2>/dev/null | lock_version || true)"
[ -n "$locked" ] \
  || refuse "Cargo.lock as committed names no Version for my_tool; the lock file must be committed with the bump"
[ "$locked" = "$version" ] \
  || refuse "Cargo.lock as committed says $locked for my_tool where the manifest says $version; run 'cargo update --workspace' and commit the lock file with the bump"
```
