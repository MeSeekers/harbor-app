#!/bin/sh
set -e
mkdir -p /tmp/lists /etc/app/feed
for f in /etc/app/seeds/*.yaml; do
  b=$(basename "$f")
  [ -f "/tmp/lists/$b" ] || cp "$f" "/tmp/lists/$b"
done
sed "s/__UUID__/$APP_UUID/g" /etc/app/core.yaml.tmpl > /etc/app/core.yaml
sed -e "s/__TOKEN__/$FEED_TOKEN/g" -e "s/:8080/:${PORT:-10000}/" /etc/app/edge.conf.tmpl > /etc/app/edge.conf
python3 /usr/local/bin/make_feed.py --domain "$APP_DOMAIN" --uuid "$APP_UUID" \
  --countries AE,AR,AU,BR,CA,CR,ES,FR,GB,GD,GE,HR,HU,ID,IN,JP,KG,KR,LV,MX,NL,PA,PL,RU,SA,SE,TH,UA,US,VE,VN \
  --out /etc/app/feed/list.txt
GOMEMLIMIT=280MiB /usr/local/bin/core -d /tmp -f /etc/app/core.yaml &
GOMEMLIMIT=48MiB /usr/local/bin/refresh &
python3 /usr/local/bin/probe.py &
exec env GOMEMLIMIT=64MiB /usr/local/bin/edge run --config /etc/app/edge.conf --adapter caddyfile
