#!/usr/bin/env bash
# Usage: smoke.sh <FreeSWITCH source dir>
set -euo pipefail

src=$1
root=$(cd "$(dirname "$0")/.." && pwd)

cp -R "$src/conf/vanilla" /tmp/conf
cp -n "$src"/src/mod/*/*/conf/autoload_configs/*.xml /tmp/conf/autoload_configs/
sed -i 's|name="listen-ip" value="[^"]*"|name="listen-ip" value="127.0.0.1"|' \
  /tmp/conf/autoload_configs/event_socket.conf.xml
sed -i 's|cmd="stun-set" data="\([a-z_]*\)=[^"]*"|cmd="set" data="\1=127.0.0.1"|' /tmp/conf/vars.xml

mkdir -p /tmp/fs
trap 'freeswitch -stop -run /tmp/fs > /dev/null 2>&1 || true' EXIT
freeswitch -nc -nonat -conf /tmp/conf -log /tmp/fs -db /tmp/fs -run /tmp/fs

for _ in $(seq 60); do
  fs_cli -x status >/dev/null 2>&1 && break
  sleep 1
done
fs_cli -x status

failed=0
for mod in $(sed -n 's|^[a-z_]*/||p' "$root/modules.conf"); do
  result=$(fs_cli -x "load $mod")
  if [[ $(fs_cli -x "module_exists $mod") == true ]]; then
    echo "loaded: $mod"
  else
    echo "not loaded: $mod ($result)" >&2
    failed=1
  fi
done

exit $failed
