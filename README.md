# freeswitch

Debian packages of [FreeSWITCH](https://github.com/signalwire/freeswitch) and the libraries it needs, built from unmodified upstream sources for the Webitel apt repository.

## What is built

| Source | How it is built |
|---|---|
| [sofia-sip](https://github.com/freeswitch/sofia-sip), [spandsp](https://github.com/freeswitch/spandsp) | upstream's own `.github/docker/debian/<codename>/<platform>/Dockerfile` |
| [FreeSWITCH](https://github.com/signalwire/freeswitch) | [`freeswitch.Dockerfile`](freeswitch.Dockerfile), with the modules from [`modules.conf`](modules.conf) |
| [music on hold](https://github.com/freeswitch/freeswitch-sounds) | [`music.Dockerfile`](music.Dockerfile), which runs upstream's `debian.sh` |

The upstream versions are pinned in `env` of [`workflow.yml`](.github/workflows/workflow.yml). Every cell of [`build-matrix.json`](build-matrix.json) (Debian release × architecture) gets its own set of packages, built by [`build.yml`](.github/workflows/build.yml). The packages are then installed in a clean container ([`smoke.Dockerfile`](smoke.Dockerfile)) and FreeSWITCH has to load every module from `modules.conf`.

## Changing what is built

- **New Debian release or architecture:** add a row to `build-matrix.json`. Upstream has to ship a Dockerfile for it under `.github/docker/debian/<codename>/`.
- **New module:** add a line to `modules.conf`, in the format of upstream's `debian/modules.conf`.
- **New upstream version:** change the version in `env` of `workflow.yml`. Renovate opens these pull requests on its own.

## Channels

| Event | apt component |
|---|---|
| pull request from a branch of this repository | nothing is published |
| push to `main` | `dev`, after the packages are deployed to the development and testing hosts |
| manual run on `main` with `release` checked | `main`, plus a GitHub Release |

After a partial failure use "Re-run failed jobs". "Re-run all jobs" rebuilds the packages under the same version, and the apt repository would end up with different files for it.

## Building locally

Check out the upstream sources at the pinned versions into `src/freeswitch`, `src/sofia-sip` and `src/spandsp`, then:

```bash
codename=bookworm arch=arm64

for source in sofia-sip spandsp; do
  docker build --file "src/$source/.github/docker/debian/$codename/$arch"*/Dockerfile \
    --build-arg BUILD_NUMBER=0 --build-arg GIT_SHA="$(git -C "src/$source" rev-parse --short=10 HEAD)" \
    --output type=local,dest=out "src/$source"
done

docker build --file freeswitch.Dockerfile --build-context src=src/freeswitch --build-context deps=out \
  --build-arg CODENAME="$codename" --build-arg ARCH="$arch" --build-arg VERSION="1.11.5+$codename-0" \
  --build-arg JOBS="$(nproc)" --output type=local,dest=out .

scripts/collect.sh out dist "$codename"

docker build --file smoke.Dockerfile --build-context src=src/freeswitch --build-arg CODENAME="$codename" .
```
