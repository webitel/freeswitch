# syntax=docker/dockerfile:1

# Based on upstream's .github/docker/debian/<codename>/<platform>/public.release.Dockerfile.
# Build contexts: `src` is the FreeSWITCH source tree, `deps` holds the sofia-sip and spandsp
# packages built for the same codename and architecture.

ARG CODENAME=trixie
FROM debian:${CODENAME} AS builder

ARG CODENAME
ARG ARCH
ARG VERSION
ARG JOBS=1

SHELL ["/bin/bash", "-c"]
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get -q update \
    && apt-get -yq install \
        apt-transport-https \
        build-essential \
        ca-certificates \
        cmake \
        curl \
        debhelper \
        devscripts \
        dh-autoreconf \
        dos2unix \
        doxygen \
        git \
        graphviz \
        libglib2.0-dev \
        libssl-dev \
        lsb-release \
        pkg-config \
        wget

COPY --from=deps *.deb /deps/
RUN cd /deps \
    && dpkg-scanpackages . > Packages \
    && echo "deb [trusted=yes] file:/deps ./" > /etc/apt/sources.list.d/deps.list

COPY --from=src . /data
COPY modules.conf /modules.conf
WORKDIR /data

RUN ./debian/util.sh prep-create-dsc -a "${ARCH}" -f /modules.conf "${CODENAME}"

RUN apt-get -q update \
    && mk-build-deps \
        --install \
        --remove debian/control \
        --tool "apt-get --yes --no-install-recommends" \
    && apt-get --yes --fix-broken install

# debian/rules always builds the ESL Python and Perl bindings, but upstream declares what
# they need only as build dependencies of mod_python3 and mod_perl.
RUN apt-get -yq install --no-install-recommends \
        libgdbm-compat-dev \
        libperl-dev \
        python3-setuptools

ENV DEB_BUILD_OPTIONS="parallel=${JOBS}"

RUN dch -b -m -v "${VERSION}" --force-distribution -D "${CODENAME}" "Webitel build." \
    && debuild -b -us -uc \
    && mkdir /OUT \
    && mv -v ../*.deb /OUT/

FROM scratch
COPY --from=builder /OUT/ /
