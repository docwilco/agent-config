#!/usr/bin/env bash
# Refresh (or, with --check, verify) the committed sqlx offline data in
# .sqlx/: the query macros compile against it on any checkout with no
# database at hand, the image builds with it, and the sqlx stage of
# scripts/checks.sh fails when it no longer matches the queries.
#
# A scratch database is built from migrations/ under the target directory
# (the schema the queries are checked against is exactly what the
# migrations make), then `cargo sqlx prepare` runs over every target of
# every crate. Needs jq, to read cargo's answers about where the target
# directory is and which sqlx Cargo.lock resolved, and sqlx-cli at that
# version:
#
#     apt-get install jq
#     cargo install sqlx-cli --version "$(cargo metadata --format-version 1 --locked |
#       jq -r '.packages[] | select(.name == "sqlx") | .version')" --locked \
#       --no-default-features --features sqlite
#
# `cargo sqlx prepare` sets the mtime of every target's source file of
# every workspace member that depends on sqlx-macros to now (sqlx-cli
# 0.9.0, src/prepare.rs, minimal_project_recompile_action; the list is
# targets[].src_path, so the lib and bin roots and every integration
# test), so that its own `cargo check` reruns the query macros. Cargo marks
# a unit stale when a source in its dep-info is newer than the unit's
# fingerprint, so every unit built before this script ran would be dirty
# at the next build: under the pre-commit hook the clippy, test and doc
# stages would compile the whole workspace again on a commit that changed
# no Rust. So the mtimes are saved before the prepare and put back
# after it, below.
#
# Written for SQLite; for another engine change the sqlx-cli feature and
# the DATABASE_URL scheme below.
#
# Usage: scripts/sqlx-prepare.sh [--check]
set -euo pipefail
cd "$(dirname "$0")/.."

command -v jq >/dev/null || {
  echo "sqlx-prepare: jq is required:" >&2
  echo "    apt-get install jq" >&2
  exit 1
}

# The data's format is the tool's, so sqlx-cli at another version than
# the crate Cargo.lock resolved could write data the macros misread, or
# call fresh data stale. sqlx-cli installs two binaries and this script
# runs both: `sqlx` for the scratch database, `cargo-sqlx` (as `cargo
# sqlx`) for the prepare, which writes and checks the data. Each is
# checked, since a binary replaced by hand leaves the other behind.
pinned="$(cargo metadata --format-version 1 --locked |
  jq -r '.packages[] | select(.name == "sqlx") | .version')"
install="cargo install sqlx-cli --version $pinned --locked --no-default-features --features sqlite"
command -v sqlx >/dev/null && command -v cargo-sqlx >/dev/null || {
  echo "sqlx-prepare: sqlx-cli is required:" >&2
  echo "    $install" >&2
  exit 1
}
for tool in "sqlx" "cargo sqlx"; do
  installed="$($tool --version | awk '{print $2}')"
  [ "$installed" = "$pinned" ] || {
    echo "sqlx-prepare: \`$tool\` is sqlx-cli $installed; Cargo.lock's sqlx is $pinned:" >&2
    echo "    $install" >&2
    exit 1
  }
done

# Cargo exports no variable for the target directory: CARGO_TARGET_DIR is
# one cargo reads, and a config file can set the directory as well, so
# only cargo knows the answer. --no-deps keeps the call offline and to a
# few hundredths of a second; --format-version 1 pins the JSON shape.
# Under the pre-commit hook the answer is the snapshot's own target
# directory, cargo's default for the snapshot's workspace.
metadata="$(cargo metadata --format-version 1 --no-deps)"
target_dir="$(jq -r .target_directory <<<"$metadata")"
scratch="$target_dir/sqlx"
mkdir -p "$scratch"

# The files sqlx-cli will touch, from the same answer it reads them from:
# every target's source file of every workspace member, so a new test file
# is in the list without a change here; an empty list means jq failed
# inside the substitution, where set -e cannot see it, so it is refused
# rather than run with nothing saved. A copy of each source keeps its
# bytes and its mtime (cp -p), and the mtime goes back with `touch -r`, at
# full precision and with no date string parsed, only to a source whose
# bytes are still the copy's: one edited or checked out while this ran
# keeps its new mtime, or cargo would call its stale unit fresh. The
# sources are the targets' roots, a handful of files. The restore is an
# EXIT trap, so a failed
# --check (the hook's normal red), an error below or an interrupt restores
# too, and the script's exit status stays the prepare's: set -e is off
# inside the trap, since under it one failed touch would end the restore
# early and make the status its own; -c on the way back skips a source
# removed meanwhile instead of recreating it empty.
# The directory is removed by the trap from the moment it exists. sqlx's
# own check units are fingerprinted after the touch, so under the restored
# mtime they are fresh as well; the next prepare touches again, so the
# query macros still rerun for the check.
mapfile -t sources < <(jq -r '.packages[].targets[].src_path' <<<"$metadata")
[ "${#sources[@]}" -gt 0 ] || {
  echo "sqlx-prepare: cargo metadata named no target source file" >&2
  exit 1
}
saved_mtimes="$(mktemp -d "$scratch/saved_mtimes.XXXXXX")"
trap 'rm -rf "$saved_mtimes"' EXIT
restore_mtimes() {
  local i
  set +e
  for i in "${!sources[@]}"; do
    cmp -s "$saved_mtimes/$i" "${sources[$i]}" &&
      touch -c -r "$saved_mtimes/$i" "${sources[$i]}"
  done
  rm -rf "$saved_mtimes"
}
for i in "${!sources[@]}"; do cp -p "${sources[$i]}" "$saved_mtimes/$i"; done
trap restore_mtimes EXIT
rm -f "$scratch/schema.db" "$scratch/schema.db-wal" "$scratch/schema.db-shm"
export DATABASE_URL="sqlite://$scratch/schema.db"
sqlx database create
sqlx migrate run --source migrations
# The arguments after `--` go to the `cargo check` sqlx-cli runs:
# --workspace reaches every crate whatever the default members are, and
# --all-targets puts the tests' queries in .sqlx/ too, so `cargo test`
# needs no database either.
#
# --target-dir gives that check a target directory of its own under the
# workspace's. The touch above reaches a crate's build.rs too (a build
# script is a target), and the check runs before the mtimes come back, so
# in the shared target it reruns the build script; a rerun counts as
# rebuilt whatever it wrote, and the next build of that crate (the hook's
# test stage) compiles it again, with everything that links it. In a
# directory of its own the check reruns it there, and the shared target,
# under the restored mtimes, stays fresh. The price is a second set of
# check artifacts for the dependencies, from sccache where it has them,
# rebuilt after the hook's sweep empties it (a commit that skips this
# stage uses none of it). A flag and not CARGO_TARGET_DIR, which sccache
# would put in every compile's cache key.
cargo sqlx prepare --workspace "$@" -- --workspace --all-targets \
  --target-dir "$scratch/check"
