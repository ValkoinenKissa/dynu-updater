#!/bin/sh

set -eu

DOMAIN="${DYNU_HOSTNAME:?DYNU_HOSTNAME requerido}"
INTERVAL="${UPDATE_INTERVAL:-300}"
SECRET="/run/secrets/dynu_credentials"
URL="https://api-ipv4.dynu.com/nic/update"

log() {
    printf '[%s] %s\n' "$(date -u '+%Y-%m-%d %H:%M:%S UTC')" "$1"
}

case "$INTERVAL" in
    ''|*[!0-9]*) exit 1 ;;
esac

if [ "$INTERVAL" -lt 300 ]; then
    log "ERROR: Intervalo minimo de 300 segundos"
    exit 1
fi

if [ ! -r "$SECRET" ]; then
    log "ERROR: Secreto no legible"
    exit 1
fi

trap 'exit 0' TERM INT

log "Dynu Updater iniciado"
log "Dominio: $DOMAIN"
log "Intervalo: ${INTERVAL}s"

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
        --get \
        --data-urlencode "hostname=$DOMAIN" \
        --data-urlencode "myipv6=no" \
        "$URL"); then

        case "$RESPONSE" in

            good|good\ *)
                log "OK: IP actualizada ($RESPONSE)"
                STATUS=0
                ;;

            nochg|nochg\ *)
                log "OK: IP sin cambios ($RESPONSE)"
                STATUS=0
                ;;

            911*)
                log "AVISO: Dynu en mantenimiento"
                DELAY=600
                ;;

            badauth*|nohost*|abuse*|notfqdn*)
                log "ERROR: Credenciales, dominio o bloqueo"
                DELAY=3600
                ;;

            servererror*|dnserr*)
                log "ERROR: Fallo temporal de Dynu"
                DELAY=600
                ;;

            *)
                log "ERROR: Respuesta inesperada"
                DELAY=600
                ;;

        esac

    else

        log "ERROR: Fallo de comunicacion HTTPS"
        DELAY=600

    fi

    if [ "${1:-}" = "--once" ]; then
        exit "$STATUS"
    fi

    if [ "$DELAY" -lt "$INTERVAL" ]; then
        DELAY="$INTERVAL"
    fi

    log "Proxima comprobacion en ${DELAY}s"

    sleep "$DELAY" &
    wait "$!"

done