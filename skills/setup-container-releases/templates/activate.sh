#!/bin/sh
# Make one installed version the active one: every binary in
# /usr/local/lib/__PROJECT__/<version>/ gets its /usr/local/bin symlink
# flipped, each with one rename (atomic; a running program keeps its old
# inode until it execs).
set -eu
version=$1
dir=/usr/local/lib/__PROJECT__/$version
[ -d "$dir" ] || { echo "no such version: $dir" >&2; exit 1; }
for bin in "$dir"/*; do  # every file here is a binary: COPY_EXCLUDE keeps the rest out
    name=$(basename "$bin")
    ln -s "$bin" "/usr/local/bin/.$name.new"
    mv -T "/usr/local/bin/.$name.new" "/usr/local/bin/$name"
done
echo "active: $version"
