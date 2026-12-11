curl --disable \
    --ipv4 \
    --silent \
    --show-error \
    --fail \
    --proto '=https' \
    --noproxy '*' \
    --basic \
    --netrc-file /run/secrets/dynu_credentials \
    --connect-timeout 10 \
    --max-time 30 \
    --get \
    --data-urlencode "hostname=$DOMAIN" \
    --data-urlencode "myip=10.0.0.0" \
    --data-urlencode "myipv6=no" \
    "https://api.dynu.com/nic/update"