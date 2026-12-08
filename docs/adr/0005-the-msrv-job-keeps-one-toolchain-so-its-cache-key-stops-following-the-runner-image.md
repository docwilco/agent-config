# The MSRV job keeps one toolchain, so rust-cache's environment hash stops following the runner image

ADR 0003 described rust-cache's environment hash as the rustc and cargo in use plus the CARGO/CC/CFLAGS/CXX/CMAKE/RUST variables. It is wider than that: rust-cache runs `rustup toolchain list` and hashes `rustc -vV` of **every installed toolchain**, not only the default. On a private project (2026-10-20) every cargo job restored the previous run's cache on the second push except the MSRV job, which found no cache on either run and ran its `cargo check --workspace --all-targets` cold both times (8 m 22 s, then 5 m 45 s). `ubuntu-latest` had two image versions in rotation, 20261012.601 with rustc 1.99.0 preinstalled and 20261015.610 with 1.99.1. The stable jobs are unaffected: `dtolnay/rust-toolchain@stable` updates the image's own stable toolchain to the current release, so the list is the same on either image. The MSRV job installs its toolchain *beside* the image's stable, so its list was `{1.94.1, 1.99.0}` on one image and `{1.94.1, 1.99.1}` on the other: two environment hashes (`08a441f5`, `3956bfa2`), two caches, and which one the job looked for depended on the runner it landed on. The same mechanism would give the job a cold run at every stable release, which it never uses.

The `msrv` job in `skills/setup-rust/templates/ci.yml` now runs `rustup toolchain uninstall stable` between the toolchain step and `cargo-cached`, with a comment saying why. The toolchain step (`dtolnay/rust-toolchain@master` with the manifest's `rust-version`) makes the MSRV toolchain the default, and nothing after it needs stable: the version-reading step's `cargo metadata` runs before it on the image's stable, and `cargo-cached` installs cargo-sweep through `cargo-binstall`'s release binaries. The environment hash then depends on the MSRV toolchain alone, which is the same on every image and moves only when `rust-version` does.

## Considered options

- `rustup update stable` in the job instead of the uninstall. One hash on both images, but a cold MSRV run at every stable release for a toolchain the job does not use.
- A fixed `key` input on the cache for the MSRV job. Hides a real change of the MSRV toolchain (a point release, a `rust-version` bump) behind a stale cache; rust-cache's own hash is the right one once the list holds one toolchain.
- Leave it. A cold MSRV job on a share of pushes that depends on the image rollout, and on every push while one image version is in rotation whose preinstalled stable the saved cache did not see.

## Consequences

- The MSRV job's cache is found on every run whose `rust-version` and dependencies match the last save, whichever image version the runner has.
- ADR 0003's description of the environment hash is read with this correction: every installed toolchain, not the default alone. Any future job that installs a second toolchain beside the image's stable (a nightly for a docs or miri job, say) has the same choice to make.
- The template and the repository's workflow are the same job; a change to one is a change to both in the same commit. The project it was found on carries it; the two-run verification on main (the second run restores what the first saved, on whichever image each lands) is that issue's last checklist line.
