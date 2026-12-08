#!/usr/bin/env bash
# Make the Release tag, in the GitHub Release shape (the container shape's
# release job makes its own on a green run of main). Reads the Version
# from the project and puts the annotated git tag v<Version> on HEAD, so
# the two cannot disagree. Annotated, because `git push --follow-tags`
# carries main and an annotated tag in one push and leaves a lightweight
# one behind.
#
# It refuses unless the tree is clean, HEAD is on main, HEAD is the bump
# commit (its Version differs from its parent's), and the Release tag is
# new. The Release tag belongs on the last commit of the batch, the bump:
# the Version the tag's run builds is then the one the tag names.
#
# The project name in the tag message, the Version read (from the
# checked-out tree), the parent commit's Version read (from its manifest as
# committed, `git show HEAD^:<manifest>`) and the lock guard below (the
# check that a committed lock file carries the Version, or empty) are the
# project's and its language's fills; release-conventions' tag-script.md
# names them.
#
# Usage: scripts/release-tag.sh
set -euo pipefail
cd "$(dirname "$0")/.."

refuse() {
  echo "release-tag: $1" >&2
  exit 1
}

[ -z "$(git status --porcelain)" ] \
  || refuse "the tree is not clean; commit or remove what git status shows"

branch="$(git symbolic-ref --quiet --short HEAD || true)"
[ "$branch" = main ] \
  || refuse "HEAD is not on main (it is on '${branch:-a detached commit}')"

version="$(__VERSION_READ__)"
[ -n "$version" ] || refuse "no Version could be read"

# The two shapes a Release takes: a Release and a Release candidate.
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-rc\.[0-9]+)?$ ]] \
  || refuse "the Version '$version' is neither X.Y.Z nor X.Y.Z-rc.N, the two shapes a Release takes"

parent="$(__PARENT_VERSION_READ__ || true)"
# A parent whose Version cannot be read must not pass for a different one.
if git rev-parse --quiet --verify 'HEAD^' >/dev/null && [ -z "$parent" ]; then
  refuse "cannot read the parent commit's Version, so cannot tell whether HEAD is the bump commit"
fi
[ "$parent" != "$version" ] \
  || refuse "HEAD is not the bump commit: its parent already says $version. The Release tag goes on the bump, the last commit before the push"

__LOCK_GUARD__

tag="v$version"
git rev-parse --quiet --verify "refs/tags/$tag" >/dev/null \
  && refuse "the Release tag $tag already exists; a new Release is a new Version"

git tag --annotate "$tag" --message "__PROJECT__ $version"
echo "release-tag: $tag is on $(git rev-parse --short HEAD); push with: git push --follow-tags"
