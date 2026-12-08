#!/usr/bin/env bash
# Prune the registry: the Release list comes from git's tags (the release
# job makes a tag only on a green run, so the tags are exactly the
# Releases, ADR 0007); the newest __KEEP_RELEASES__ Releases and
# __KEEP_CANDIDATES__ Release candidate are kept by name, the newest
# __KEEP_UNRELEASED__ unreleased images (hash-tagged, pushed by main,
# named by no Release) by age, and scripts/prune-images.jq says which of
# the package's versions go. The counts live here and nowhere else.
# Private package storage is metered. The release job runs this at the
# end of every push to main, so there is one answer to what the registry
# keeps. A listing that is not a list (an error body) stops the script
# before anything is deleted, and so does a filter that fails. Needs the
# repository's tags fetched (the job checks out with the history) and gh
# with a token that may delete the package: in CI the job's GITHUB_TOKEN
# under `packages: write`, which deletes only while the package inherits
# the repository's access (unproven on GHCR, ADR 0006; a refusal here is
# a `delete:packages` token or the package's access settings); on a dev
# box a token with that scope. The package belongs to a user; an
# organisation's is under /orgs/.
#
# Usage: scripts/prune-images.sh <owner>/<repo>     (GH_TOKEN set)
set -euo pipefail
cd "$(dirname "$0")/.."

repository="${1:?usage: $0 <owner>/<repo>}"
owner="${repository%%/*}"
name="${repository#*/}"
releases=__KEEP_RELEASES__
candidates=__KEEP_CANDIDATES__
unreleased=__KEEP_UNRELEASED__
versions_url="/users/$owner/packages/container/$name/versions"

# The kept names, newest Version first: git sorts X.Y.Z by number and
# puts X.Y.Z-rc.N before X.Y.Z, so a candidate never outranks its
# Release. The image tag is the Version without the v.
keep="$( {
  git tag --list 'v[0-9]*.[0-9]*.[0-9]*' --sort=-version:refname | grep -v -- '-rc\.' | head -n "$releases"
  git tag --list 'v[0-9]*.[0-9]*.[0-9]*-rc.[0-9]*' --sort=-version:refname | head -n "$candidates"
} | sed 's/^v//' | jq -R . | jq -s .)"
echo "prune-images: keeping by name: $(jq -r 'join(" ")' <<<"$keep")"

versions="$(mktemp)"
trap 'rm -f "$versions"' EXIT
gh api --paginate "$versions_url?per_page=100" | jq -s add > "$versions"
jq -e 'type == "array"' "$versions" > /dev/null
doomed="$(jq -r --argjson keep "$keep" --argjson unreleased "$unreleased" -f scripts/prune-images.jq "$versions")"
if [ -z "$doomed" ]; then
  echo "prune-images: nothing to delete"
  exit 0
fi
for id in $doomed; do
  echo "prune-images: deleting package version $id"
  gh api --method DELETE "$versions_url/$id"
done
