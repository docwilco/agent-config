#!/usr/bin/env bash
# A deploy is a pull and a recreate. The CI workflow's image job pushed
# the image to the registry on a push to main and its release job named
# it by Version when it cut the Release; this pulls it and restarts the
# unit. Placed as scripts/deploy-__PROJECT__.sh and copied to the server,
# where it runs outside the repo: the name says which project it deploys.
#
# Usage: deploy-__PROJECT__.sh [Version]
#
# With a Version (0.4.2 or v0.4.2; a Release candidate's is 0.4.2-rc.1)
# the image pulled is that Release's and no other, so a deploy made before
# the release job has tagged it fails here instead of running the previous
# Release. With none it is :latest, the last Release that was not a
# candidate. __PROJECT_UPPER___IMAGE overrides both, for a rollback pinned
# to a hash.
set -euo pipefail

image_tag=${1:-latest}
image=${__PROJECT_UPPER___IMAGE:-__REGISTRY__:${image_tag#v}}
docker pull "$image" || {
    if [ $# -gt 0 ] && [ -z "${__PROJECT_UPPER___IMAGE:-}" ]; then
        echo "deploy: no image $image to pull; if the Release tag was just pushed, the release job has not tagged its image yet" >&2
    else
        echo "deploy: could not pull $image" >&2
    fi
    exit 1
}

if systemctl is-enabled --quiet __PROJECT__.service 2>/dev/null; then
    # The unit runs the image its own __PROJECT_UPPER___IMAGE names (:latest
    # as shipped) and never pulls, so a named Version or a pinned hash has
    # to be given that name on this box or the restart runs what was
    # there before. The name moves here only, never in the registry; the
    # next deploy with no Version pulls the registry's :latest and moves
    # it back.
    unit_image="$(systemctl show __PROJECT__.service --property Environment --value \
        | tr ' ' '\n' | sed -n 's/^__PROJECT_UPPER___IMAGE=//p')"
    unit_image=${unit_image:-__REGISTRY__:latest}
    [ "$image" = "$unit_image" ] || docker tag "$image" "$unit_image"
    sudo systemctl restart __PROJECT__.service
    sudo systemctl --no-pager status __PROJECT__.service
else
    echo "no __PROJECT__.service; recreating the container directly"
    data=${__PROJECT_UPPER___DATA:-/var/lib/__PROJECT__}
    etc=${__PROJECT_UPPER___ETC:-/etc/__PROJECT__}
    # As the unit's pre-step: remove a leftover only if there is one.
    docker container inspect __PROJECT__ >/dev/null 2>&1 && docker rm -f __PROJECT__
    # The same run line the unit uses; the env file's secrets reach the
    # container through the -e flags of RUN_FLAGS, as under the unit.
    set -a; . "$etc/__PROJECT__.env"; set +a
    docker run -d --name __PROJECT__ --rm --stop-timeout 35 \
        __RUN_FLAGS__ \
        -v "$data:/data" -v "$etc:/etc/__PROJECT__:ro" \
        "$image"
fi
