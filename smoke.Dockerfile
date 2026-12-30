# syntax=docker/dockerfile:1

# Build contexts: the main one is this repository with dist/ filled by scripts/collect.sh,
# `src` is the FreeSWITCH source tree.

ARG CODENAME=trixie
FROM debian:${CODENAME}

ARG CODENAME

ENV DEBIAN_FRONTEND=noninteractive

RUN --mount=type=bind,target=/repo \
    apt-get -q update \
    && apt-get -yq install --no-install-recommends "/repo/dist/deploy/${CODENAME}"/*.deb

# Without its own network FreeSWITCH would share ports with the builds running next to it.
RUN --network=none \
    --mount=type=bind,target=/repo \
    --mount=type=bind,from=src,target=/src \
    /repo/scripts/smoke.sh /src
