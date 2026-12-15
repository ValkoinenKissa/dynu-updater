# Dynu Updater

[![Build and publish to Docker Hub](https://github.com/ValkoinenKissa/dynu-updater/actions/workflows/publish-dockerhub.yml/badge.svg)](https://github.com/ValkoinenKissa/dynu-updater/actions/workflows/publish-dockerhub.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache--2.0-blue.svg)](LICENSE)

Dynu Updater keeps a Dynu DNS hostname pointed at your current public IPv4 address. It runs as a small Docker container and checks Dynu at a configurable interval.

## Features

- Uses the Dynu update API over HTTPS.
- Runs continuously, with a minimum update interval of 300 seconds.
- Reads Dynu credentials from a mounted secret file, not from the image or environment variables.
- Runs with a read-only filesystem, no Linux capabilities, and `no-new-privileges` enabled.
- Supports `linux/amd64` and `linux/arm64`.

## Lightweight and auditable

The runtime image is based on Alpine Linux and adds only `curl` and `ca-certificates` as runtime packages. There is no Python, Node.js, Java, or other application runtime. The updater itself is a small POSIX shell script that you can [read in the repository](update.sh).

The image still includes Alpine and the transitive packages required by `curl`; a small dependency footprint is not a guarantee of zero vulnerabilities. Each release includes an SBOM and build provenance, and Docker Scout can be used to inspect published images for known vulnerabilities and available updates.

## Requirements

- Docker Engine with the Docker Compose plugin.
- A Dynu account, a hostname configured in Dynu, and its update credentials.

## Quick start

The image must be published to Docker Hub before it can be pulled.

Clone this repository and create the local configuration:

```sh
git clone https://github.com/ValkoinenKissa/dynu-updater.git
cd dynu-updater
cp .env.example .env
mkdir -p secrets
cp secrets/dynu.netrc.example secrets/dynu.netrc
```

Edit `.env` and set:

- `DYNU_HOSTNAME` to the Dynu hostname to update.
- `PUID` and `PGID` to the user and group IDs that should run the container. `id -u` and `id -g` print the current user's IDs.

Edit `secrets/dynu.netrc` with your Dynu update credentials:

```text
machine api.dynu.com
login YOUR_DYNU_USERNAME
password YOUR_DYNU_IP_UPDATE_PASSWORD
```

Restrict access to the credentials file:

```sh
chmod 600 secrets/dynu.netrc
```

Mode `600` allows only the file owner to read and write it; group and other users have no access. Since the container runs as `PUID:PGID`, set `PUID` to the file owner's ID (usually `id -u`) so the container can read the secret. If the owner should not be able to modify it either, use `chmod 400` instead.

Never commit `secrets/dynu.netrc` or put Dynu credentials in `.env`.

Start the service:

```sh
docker compose pull
docker compose up -d
```

View logs or stop the service:

```sh
docker compose logs -f dynu-updater
docker compose down
```

## Configuration

| Variable | Required | Default | Description |
| --- | --- | --- | --- |
| `DYNU_HOSTNAME` | Yes | — | The Dynu hostname to update |
| `UPDATE_INTERVAL` | No | `300` | Check interval in seconds; values below 300 are rejected |
| `PUID` | Yes | `1000` in `.env.example` | Container user ID; must own or be able to read the secret file |
| `PGID` | Yes | `1000` in `.env.example` | Container group ID |

Dynu response handling:

- `good` and `nochg` are successful updates.
- Temporary network or Dynu errors are retried after a delay.
- Authentication, hostname, or abuse errors are retried after one hour.

## Container image

The release workflow builds and publishes the image to Docker Hub for `linux/amd64` and `linux/arm64`:

```text
docker.io/valkoinenkissa/dynu-updater:latest
```

In the Compose file, replace `latest` with a specific version tag to pin an image version.

Stable Git tags automatically publish matching Docker Hub tags. For example, pushing Git tag `v1.2.3` publishes `1.2.3`, `1.2`, `1`, and `latest`. Use `1.2.3` for a fixed version; `1.2`, `1`, and `latest` move forward as new stable releases are published.

## License

This project is distributed under the Apache License 2.0. See [LICENSE](LICENSE).