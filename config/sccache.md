# sccache on the dev box

The dev box is a container, and a rebuild of it loses everything below
except `~/.cargo/config.toml`. That file names the rustc wrapper, so after
a rebuild every cargo command fails with

    error: could not execute process `/usr/local/bin/sccache-rustc ...` (never executed)

until the three pieces are back. `RUSTC_WRAPPER=` (set empty) in front of a
cargo command switches the wrapper off for that command, which is how the
first piece gets built.

## The three pieces

| Piece | Where it lives | Source |
| --- | --- | --- |
| sccache, a git build of mozilla/sccache at `cfb169c2` | `/usr/local/bin/sccache` | the command below |
| the rustc wrapper | `/usr/local/bin/sccache-rustc` | [`sccache/sccache-rustc`](sccache/sccache-rustc) |
| the cache settings: a disk cache at `/root/.cache/sccache`, 60 GiB | `~/.config/sccache/config` | [`sccache/config`](sccache/config) |

`~/.cargo/config.toml` holds the line that ties them in, and survives a
rebuild:

```toml
[build]
rustc-wrapper = "/usr/local/bin/sccache-rustc"
```

## Why a git build

The release, 0.19.0, misses the `SCCACHE_BASEDIRS` fix: stripping the
`env!("OUT_DIR")` value that serde_core, thiserror and serde_json read
(mozilla/sccache#2918), a miss every crate above them inherits, so a second
worktree compiles nearly everything again. `cfb169c2` has it; it still
reports itself as `sccache 0.19.0`, so the version line does not tell the
two apart: `cargo install --list --root /usr/local` names the commit. When a release after
0.19.0 exists, it replaces the git build and this section goes.

A copy of the 0.19.0 release sat beside it as
`/usr/local/bin/sccache-0.19.0-release`, for comparing the two; nothing
needs it.

## Restoring after a rebuild

```sh
RUSTC_WRAPPER= cargo install --git https://github.com/mozilla/sccache --rev cfb169c2 --locked --root /usr/local sccache
install -m 755 ~/agent-config/config/sccache/sccache-rustc /usr/local/bin/sccache-rustc
install -D -m 644 ~/agent-config/config/sccache/config ~/.config/sccache/config
```

The build takes about three and a half minutes. Until it lands, the wrapper
has nothing to hand the command line to: install the wrapper after the
build, or keep `RUSTC_WRAPPER=` on cargo commands meanwhile; another
session on the box is in the same position.

`sccache` must resolve to `/usr/local/bin/sccache`: a `cargo install
sccache` into `~/.cargo/bin` comes first on `PATH` and shadows the git
build for the pre-commit hook, which calls `sccache` by name. Remove it
with `cargo uninstall sccache` once nothing compiles through it.

**Done when:** a plain `cargo check` in a workspace passes, and `sccache
--show-stats` names `/root/.cache/sccache` as the cache location with a
60 GiB maximum.

## What the wrapper does and does not do

The wrapper sets `SCCACHE_BASEDIRS` to the checkout a compile belongs to,
taken from rustc's `--out-dir`. The sccache server, not the wrapper, does
the hashing, and it reads the variable once, when it starts
(mozilla/sccache#2984 would read it per compile). So the server every
checkout shares strips the path of the build that started it, or none when
a call without an `--out-dir` started it (`sccache --show-stats` then
prints `Base directories (none)`). The pre-commit hook therefore starts a
server of its own with its snapshot as the base directory
(`skills/setup-rust/templates/pre-commit`), and that is where the sharing
across worktrees is measured.

Restored on 2026-11-12 after a rebuild, from a description of the lost
files: the wrapper and the settings here are that restoration, not the
originals.
