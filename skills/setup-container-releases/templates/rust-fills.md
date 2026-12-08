# The Rust fills

What each slot of the [scaffold](../SKILL.md) takes when the project is Rust (a `Cargo.toml` at the root). `my_tool` stands for the executable package.

`__BUILD_STEPS__`, indented six spaces like the steps around it, in the `release-build` job; it needs `.github/actions/cargo-cached` from `/setup-rust`. The cache keeps the dependencies warm; the workspace crates rebuild each run (rust-cache drops them at every save), which is minutes less than cold and is not what carries the binaries to the image job: the workflow artifact is. A pull request's run reads main's cache and saves nothing:

```yaml
      - uses: dtolnay/rust-toolchain@stable
      - uses: ./.github/actions/cargo-cached
        with:
          shared-key: release
          save: ${{ github.event_name == 'push' }}
          run: ./scripts/release-build.sh
```

The release build script's slots (`templates/release-build.sh`):

| Slot | Fill |
| --- | --- |
| `__BUILD_COMMAND__` | `cargo build --release --locked -p my_tool`: the executable package alone, never `--workspace`, which would compile every member in release, test-support crates and maintainer tools included, minutes for binaries the image does not carry; a second package the image needs is a second `-p` |
| `__BUILD_ENV__` | `export SQLX_OFFLINE=true` when `.sqlx/` exists (the committed query data is the build's); an empty line otherwise |
| `__BUILD_STAMP__` | the build-stamp variable the executable logs, `MY_TOOL_BUILD`, which `option_env!` reads; rustc records it with its value in the dep-info |

`__COPY__` is `target/release/my_tool*` (the wildcard takes every binary the package builds, so a second `[[bin]]` needs no line) and `__COPY_EXCLUDE__` is `target/release/*.d` (cargo's dep-info files beside them). `__ARTIFACT_PATH__` is the same pair as upload-artifact takes it, indented twelve spaces under `path: |`:

```yaml
            target/release/my_tool*
            !target/release/*.d
```

The artifact's files are stored relative to their common directory, so the image job's download into `target/release` puts them where the Dockerfile's `COPY` reads.

The Dockerfile template runs the program as the unprivileged user; a program that needs a root phase before dropping privileges removes the `USER` line and drops on its own. A program with subcommands adds a `CMD` naming the serving one after the `ENTRYPOINT`, since the unit's run line passes no arguments: the bare image is the server and `docker run <image> <other subcommand>` still overrides it.
