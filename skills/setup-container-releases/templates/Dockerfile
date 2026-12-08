# One runtime-only image. Built by the CI workflow's `image` job on every
# push and pull request from what the runner built (scripts/release-build.sh,
# handed over as a workflow artifact) and, on a push to main, pushed to
# the registry as its short hash; the release job names that image by
# Version when it cuts a Release, and the server pulls it and builds
# nothing. A dev box runs the same script, then `docker build`.
#
# The base and the runner. The binaries link the glibc of the runner that
# built them and name, per function, the newest version tag that glibc
# offers; at the container's start ld.so checks every tag against this
# base's libc.so.6, and newer glibc runs older binaries, never the
# reverse. Strive for the same release on both sides (this base and the
# shipping jobs' `runs-on: ubuntu-24.04`); the hard rule, for a distroless
# base or one newer than the runners offer, is the inequality: the
# runner's glibc at or below the base's, the base moved first, the runner
# label only once the base's glibc is at or above the runner's. The check,
# on the machine that built:
#   objdump -T target/release/__MAIN_BINARY__ | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail -1
# prints at most the base's glibc version.
#
# Layer order: the apt layer first, the binaries last, so a pull after a
# code change fetches the binaries layer alone.

FROM ubuntu:24.04
ARG BUILD_VERSION=dev
# The programs the code runs, and ca-certificates for TLS. This list, the
# CI workflow's apt step and the dev-box setup move together: a program
# one of them gains, all gain in the same commit.
# tini: PID 1 in front of the program, so a child orphaned by a killed
# process is reaped instead of sitting as a zombie for the container's
# life, and every signal docker sends is forwarded unchanged.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates tini \
    && rm -rf /var/lib/apt/lists/*
# The user the program runs as. Not 1000: every Ubuntu cloud image hands
# 1000 to its first login account, and the program's files on the host
# must not be that account's. The numbers are build arguments so the data
# directory's ownership on the host is known (`chown -R 1500:1500
# /var/lib/__PROJECT__` at bring-up) and can differ for a build outside
# Actions. Ubuntu's image ships a placeholder `ubuntu` user at 1000;
# removing it is hygiene, so a base image without it must not break the
# build.
ARG __PROJECT_UPPER___UID=1500
ARG __PROJECT_UPPER___GID=$__PROJECT_UPPER___UID
RUN if id ubuntu >/dev/null 2>&1; then userdel -r ubuntu; fi \
    && groupadd --gid "$__PROJECT_UPPER___GID" __PROJECT__ \
    && useradd --uid "$__PROJECT_UPPER___UID" --gid __PROJECT__ --no-create-home --shell /usr/sbin/nologin __PROJECT__
# The binaries live in a versioned directory and /usr/local/bin holds
# symlinks to the active one: a program that execs its link on restart
# and spawns siblings from the directory the link resolves to is always
# one build with them. The COPY below takes what the runner built, the
# executable package alone, not the workspace; the wildcard the Rust fill
# uses takes every binary that package builds, so a second [[bin]] needs
# no line. --chmod: a workflow artifact comes down without
# its executable bit; what this copies is executable because this line
# says so.
COPY --chmod=755 __COPY__ /usr/local/lib/__PROJECT__/$BUILD_VERSION/
COPY scripts/activate.sh /usr/local/lib/__PROJECT__/activate
RUN /usr/local/lib/__PROJECT__/activate "$BUILD_VERSION"
USER __PROJECT__
# /data holds the mutable world.
WORKDIR /data
# Secrets arrive as environment variables from the unit's EnvironmentFile,
# never baked into the image.
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/__MAIN_BINARY__"]
# A program with subcommands (serve, migrate, check) adds `CMD ["<serve subcommand>"]`
# here: the unit's run line passes no arguments, so the bare image is the
# server, and `docker run <image> <other subcommand>` still overrides it. A
# plain binary needs no CMD.
