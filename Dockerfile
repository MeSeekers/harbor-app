FROM golang:1.25-alpine AS build
WORKDIR /src
COPY refresh/ .
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -o /refresh .

FROM alpine:3.20
RUN apk add --no-cache ca-certificates curl gzip python3 py3-websockets
RUN curl -fsSL -o /tmp/core.gz https://github.com/MetaCubeX/mihomo/releases/download/v1.19.33/mihomo-linux-amd64-v1.19.33.gz \
 && gunzip -c /tmp/core.gz > /usr/local/bin/core \
 && curl -fsSL -o /tmp/edge.tar.gz https://github.com/caddyserver/caddy/releases/download/v2.10.2/caddy_2.10.2_linux_amd64.tar.gz \
 && tar -xzf /tmp/edge.tar.gz -C /usr/local/bin caddy && mv /usr/local/bin/caddy /usr/local/bin/edge \
 && chmod +x /usr/local/bin/core /usr/local/bin/edge && rm /tmp/core.gz /tmp/edge.tar.gz
COPY --from=build /refresh /usr/local/bin/refresh
COPY etc/ /etc/
COPY seeds.tar.gz /tmp/
RUN tar -xzf /tmp/seeds.tar.gz -C /etc/app && rm /tmp/seeds.tar.gz
COPY start.sh make_feed.py probe.py /usr/local/bin/
RUN chmod +x /usr/local/bin/start.sh /usr/local/bin/refresh
EXPOSE 10000
CMD ["/bin/sh", "/usr/local/bin/start.sh"]
