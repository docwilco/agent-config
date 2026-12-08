# Which images a prune deletes. The input is the registry's list of the
# package's versions (one per image; an image's tags share its version);
# the output is the ids to delete, newest first. $keep (the Release and
# candidate names to keep, read from git's tags) and $unreleased (how
# many hash-only images to keep) come from scripts/prune-images.sh, which
# owns the counts.
#
# Kept: every image carrying a tag in $keep, and the newest $unreleased
# unreleased images (an image with only its short-hash tag, or none: what
# the image job on main pushes and no Release has named). Everything else
# goes: storage is metered, and a rollback reaches for a Release. The
# image just pushed is the newest unreleased one and the image just named
# carries a kept name, so neither is ever among the deleted.
#
# actions/delete-package-versions cannot do this: for a container it
# filters on the version's name, which is the digest, never on the tags.

def tagged(shape): any(.metadata.container.tags[]; test(shape));
def named: (.metadata.container.tags // []) as $tags | any($keep[]; . as $k | $tags | index($k) != null);
def release_shaped: tagged("^[0-9]+\\.[0-9]+\\.[0-9]+(-rc\\.[0-9]+)?$");

# The registry promises no order.
(sort_by(.created_at) | reverse) as $newest_first
| ([$newest_first[] | select(named)]
   + [$newest_first[] | select(release_shaped | not)][:$unreleased]
   | map(.id)) as $kept
| $newest_first[]
| select(.id | IN($kept[]) | not)
| .id
