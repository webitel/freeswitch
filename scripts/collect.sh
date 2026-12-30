#!/usr/bin/env bash
# Usage: collect.sh <built .deb dir> <dist dir> <codename>
#
# deploy/ is installed on hosts, extra/ is only published, the rest of the build is dropped.
set -euo pipefail
shopt -s nullglob

out=$1 dist=$2 codename=$3
root=$(cd "$(dirname "$0")/.." && pwd)
missing=0

copy() {
  local dest=$dist/$1/$codename pkg files
  shift
  for pkg in "$@"; do
    files=("$out/${pkg}"_*.deb)
    if ((${#files[@]} == 0)); then
      echo "missing: $pkg" >&2
      missing=1
      continue
    fi
    cp "${files[@]}" "$dest/"
    for dbg in "$out/${pkg}"-dbg_*.deb "$out/${pkg}"-dbgsym_*.deb; do
      cp "$dbg" "$dist/extra/$codename/"
    done
  done
}

mkdir -p "$dist/deploy/$codename" "$dist/extra/$codename"

# shellcheck disable=SC2046 # one package name per word
copy deploy freeswitch libfreeswitch1 freeswitch-systemd libsofia-sip-ua0 libspandsp4 \
  $(sed -n 's|^[a-z_]*/mod_|freeswitch-mod-|p' "$root/modules.conf" | tr _ -)
copy extra libfreeswitch-dev libsofia-sip-ua-dev libspandsp4-dev

exit $missing
