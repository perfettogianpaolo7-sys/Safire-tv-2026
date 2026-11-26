
FROM golang:1.26-alpine AS build

RUN apk add --no-cache git
WORKDIR /build

RUN git clone --depth 1 --branch feat/ezviz-discovery https://github.com/pedropaulovc/go2rtc.git .

RUN go mod download
RUN CGO_ENABLED=0 go build -ldflags="-s -w" -trimpath -o /go2rtc .

FROM alpine AS download-cdn

RUN apk add --no-cache wget
COPY --from=build /build/www/ /web/
COPY --from=build /build/docker/download_cdn.sh /tmp/
RUN sh /tmp/download_cdn.sh /web

FROM python:3.13-alpine

RUN apk add --no-cache tini ffmpeg ffplay bash curl jq alsa-plugins-pulse font-droid

COPY --from=build /go2rtc /usr/local/bin/go2rtc
COPY --from=download-cdn /web /var/www/go2rtc
COPY --from=build /build/docker/entrypoint.sh /usr/local/bin/entrypoint.sh

RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 1984 8554 8555 8555/udp

ENTRYPOINT ["/sbin/tini", "--", "/usr/local/bin/entrypoint.sh"]

VOLUME /config
WORKDIR /config
