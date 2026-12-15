FROM alpine:3.24

RUN apk add --no-cache curl ca-certificates

COPY --chmod=0555 update.sh /app/update.sh

ENTRYPOINT ["/app/update.sh"]