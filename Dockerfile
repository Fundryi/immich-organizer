FROM python:3.15-alpine
LABEL maintainer="Salvoxia <salvoxia@blindfish.info>"
ARG TARGETPLATFORM

# Latest releases available at https://github.com/aptible/supercronic/releases
ENV SUPERCRONIC_URL_BASE=https://github.com/aptible/supercronic/releases/download/v0.2.52/ \
    SUPERCRONIC_BASE=supercronic \
    CRONTAB_DIR=/script/cron \
    IS_DOCKER=1

COPY immich_auto_album.py organizer.py incremental.py requirements.txt docker/immich_auto_album.sh docker/setup_cron.sh docker/util.sh /script/

# gcc and musl-dev are required for building requirements for regex python module
RUN <<EOT
set -e
case "${TARGETPLATFORM}" in
     "linux/amd64")  SUPERCRONIC=$SUPERCRONIC_BASE-linux-amd64 SUPERCRONIC_SHA1SUM=ceb24d8f00dd413eae87e7ff0b3b10d065acbf98 ;;
     "linux/arm64")  SUPERCRONIC=$SUPERCRONIC_BASE-linux-arm64 SUPERCRONIC_SHA1SUM=142ec4bf0bbea1aef833ff03a2e720734d3e6d3f ;;
     "linux/arm/v7")  SUPERCRONIC=$SUPERCRONIC_BASE-linux-arm SUPERCRONIC_SHA1SUM=00ec0cc62c338c1252ef734cdd1515998f39e0a9 ;;
     *) exit 1 ;;
esac
[ "$TARGETPLATFORM" = "linux/arm/v7" ] && apk add gcc musl-dev
apk add tini curl
pip install --no-cache-dir -r /script/requirements.txt
chmod +x /script/setup_cron.sh /script/immich_auto_album.sh
rm -rf /tmp/* /var/tmp/* /var/cache/apk/* /var/cache/distfiles/*
[ "$TARGETPLATFORM" = "linux/arm/v7" ] && apk del gcc musl-dev
curl -fsSLO "${SUPERCRONIC_URL_BASE}${SUPERCRONIC}"
echo "${SUPERCRONIC_SHA1SUM}  ${SUPERCRONIC}" | sha1sum -c -
chmod +x "$SUPERCRONIC"
mv "$SUPERCRONIC" "/usr/local/bin/${SUPERCRONIC}"
ln -s "/usr/local/bin/${SUPERCRONIC}" /usr/local/bin/supercronic
apk del curl
# Prepare crontab and the state dir for incremental runs (mount a volume there to keep it across restarts)
mkdir $CRONTAB_DIR /script/state
chmod 0777 $CRONTAB_DIR /script/state
EOT

WORKDIR /script

USER 1000:1000

ENTRYPOINT ["tini", "-s", "-g", "--", "/script/setup_cron.sh"]
