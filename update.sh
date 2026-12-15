#!/bin/sh

set -eu

DOMAIN="${DYNU_HOSTNAME:?DYNU_HOSTNAME requerido}"
INTERVAL="${UPDATE_INTERVAL:-300}"
SECRET="/run/secrets/dynu_credentials"
URL="https://api.dynu.com/nic/update"

log() {
    printf '[%s] %s\n' "$(date -u '+%Y-%m-%d %H:%M:%S UTC')" "$1"
}

case "$INTERVAL" in
    ''|*[!0-9]*) exit 1 ;;
esac

if [ "$INTERVAL" -lt 300 ]; then
    log "ERROR: Minimum interval of 300 seconds"
    exit 1
fi

if [ ! -r "$SECRET" ]; then
    log "ERROR: Unreadable secret"
    exit 1
fi

trap 'exit 0' TERM INT

log "Dynu Updater running"
log "Domain: $DOMAIN"
log "Interval: ${INTERVAL}s"

while true; do

    DELAY="$INTERVAL"
    STATUS=1

    if RESPONSE=$(curl --disable \
        --ipv4 \
        --silent \
        --show-error \
        --fail \
        --proto '=https' \
        --noproxy '*' \
        --basic \
        --netrc-file "$SECRET" \
        --connect-timeout 10 \
        --max-time 30 \
        "$URL?hostname=$DOMAIN&myipv6=no"); then

        case "$RESPONSE" in

            good|good\ *)
                log "OK: Updated IP address ($RESPONSE)"
                STATUS=0
                ;;

            nochg|nochg\ *)
                log "OK: IP address without changes ($RESPONSE)"
                STATUS=0
                ;;

            911*)
                log "NOTICE: Dynu is under maintenance"
                DELAY=600
                ;;

            badauth*|nohost*|abuse*|notfqdn*)
                log "ERROR: Credentials, domain or abuse block"
                DELAY=3600
                ;;

            servererror*|dnserr*)
                log "ERROR: Temporary Dynu failure"
                DELAY=600
                ;;

            *)
                log "ERROR: Unexpected response from Dynu: [$RESPONSE]"
                DELAY=600
                ;;

        esac

    else

        log "ERROR: HTTPS communication error"
        DELAY=600

    fi

    if [ "${1:-}" = "--once" ]; then
        exit "$STATUS"
    fi

    if [ "$DELAY" -lt "$INTERVAL" ]; then
        DELAY="$INTERVAL"
    fi

    log "Next check in: ${DELAY}s"

    sleep "$DELAY" &
    wait "$!"

done