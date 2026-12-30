# syntax=docker/dockerfile:1

# Build context: the freeswitch-sounds source tree; only debian/ and debian.sh are used.

FROM debian:trixie AS builder

ARG VERSION

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get -q update \
    && apt-get -yq install --no-install-recommends \
        build-essential \
        ca-certificates \
        debhelper \
        devscripts \
        flac \
        sox \
        wget \
        xz-utils

COPY . /data/src
WORKDIR /data/src

RUN dch -c debian/freeswitch-music-default.changelog -b -m -v "${VERSION}" \
        --force-distribution -D unstable "Webitel build." \
    && bash -e ./debian.sh freeswitch-music-default \
    && mkdir /OUT \
    && mv -v ../freeswitch-music-default_*_all.deb /OUT/

FROM scratch
COPY --from=builder /OUT/ /
