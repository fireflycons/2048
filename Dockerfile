# Stage 1: build a static BusyBox containing only the httpd applet (~100 KB)
FROM alpine:3.20 AS builder

ARG BUSYBOX_VERSION=1.36.1

RUN apk add --no-cache gcc musl-dev make perl linux-headers \
 && wget -q https://busybox.net/downloads/busybox-${BUSYBOX_VERSION}.tar.bz2 \
 && tar xjf busybox-${BUSYBOX_VERSION}.tar.bz2 \
 && mv busybox-${BUSYBOX_VERSION} /busybox

WORKDIR /busybox

RUN make allnoconfig \
 && sed -i -e 's/^# CONFIG_STATIC is not set/CONFIG_STATIC=y/' \
           -e 's/^# CONFIG_HTTPD is not set/CONFIG_HTTPD=y/' .config \
 && yes "" | make oldconfig >/dev/null \
 && make -j"$(nproc)" \
 && strip busybox

# Only the files the game needs at runtime
COPY index.html favicon.ico /www/
COPY js /www/js
COPY meta /www/meta
COPY style/main.css /www/style/main.css
COPY style/fonts /www/style/fonts

# Stage 2: nothing but the server binary and the site
FROM scratch

COPY --from=builder /busybox/busybox /httpd
COPY --from=builder /www /www

USER 65534:65534
EXPOSE 8080

ENTRYPOINT ["/httpd", "-f", "-p", "8080", "-h", "/www"]
