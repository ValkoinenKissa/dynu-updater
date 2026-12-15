# Development guide

This guide explains how to work on Dynu Updater, validate changes, and publish container images. Since the repository is public, this guide is public too. Never add credentials, access tokens, or other secrets to it.

## Project overview

Dynu Updater is a POSIX shell script packaged in a small Alpine Linux image. It calls the Dynu IPv4 update API over HTTPS, reads authentication details from a Docker secret, and retries failed updates with a delay.

Key files:

- `update.sh`: Dynu API request, response handling, logging, and retry loop.
- `Dockerfile`: runtime image and entrypoint.
- `compose.yaml`: runtime configuration and container hardening.
- `.env.example`: sample non-secret settings.
- `secrets/dynu.netrc.example`: sample credential-file format.
- `.github/workflows/publish-dockerhub.yml`: multi-platform image publishing on stable Git tags.
- `README.md`: end-user setup and usage.

## Development setup

Requirements: Git, Docker Engine, and the Docker Compose plugin.

Clone the repository and prepare local configuration:

```sh
git clone https://github.com/ValkoinenKissa/dynu-updater.git
cd dynu-updater
cp .env.example .env
cp secrets/dynu.netrc.example secrets/dynu.netrc
```

Set `DYNU_HOSTNAME`, `PUID`, and `PGID` in `.env`. Use `id -u` and `id -g` to find the current user's IDs. Add valid Dynu credentials to `secrets/dynu.netrc`, then restrict file access:

```sh
chmod 600 secrets/dynu.netrc
```

Mode `600` grants read/write access to the file owner only; group and other users have no access. The container runs as `PUID:PGID`, so `PUID` must match the secret file owner's user ID for the container to read it. Use `chmod 400` if the owner should have read-only access.

Never commit `.env` or `secrets/dynu.netrc`. Both are excluded by `.gitignore`.

## Build and run locally

Build the image:

```sh
docker build -t dynu-updater:dev .
```

Run the service using Compose. To build the local image instead of pulling it, temporarily add `build: .` under the `dynu-updater` service in `compose.yaml`, or run the built image directly with equivalent environment and secret settings. Restore the registry image configuration before committing.

```sh
docker compose up -d
docker compose logs -f dynu-updater
docker compose down
```

Do not test against a real hostname unless you intend to change its public DNS record.

## Validate changes

Run the checks relevant to the files changed. Pull requests targeting `main` run `sh -n update.sh` automatically. The Docker Hub release workflow repeats this check before building or publishing:

```sh
sh -n update.sh
docker build -t dynu-updater:dev .
docker compose config
git diff --check
```

`docker compose config` checks the Compose file and its interpolated configuration; make sure `.env` is configured first. There are currently no automated unit tests. Test script changes with safe inputs and do not send real Dynu update requests as part of routine validation.

Preserve the container's non-root user configuration, read-only filesystem, dropped capabilities, and `no-new-privileges` security option. Keep credentials out of build arguments, image layers, environment variables, logs, and commits.

## Publish a release to Docker Hub

The GitHub Actions workflow builds and publishes `linux/amd64` and `linux/arm64` images when a stable semantic version Git tag is pushed. It derives Docker image tags automatically:

- Git tag `v1.2.3` produces Docker tags `1.2.3`, `1.2`, `1`, and `latest`.
- `1.2.3` is the immutable version-specific tag to use for reproducible deployments.
- `1.2`, `1`, and `latest` are moving tags updated by later stable releases.
- Pre-release tags such as `v1.2.3-rc.1` do not publish an image.

### One-time setup

1. Create a Docker Hub repository named `dynu-updater` under the account or organization that will own the image.
2. Create a Docker Hub access token with permission to write to that repository.
3. In GitHub, open **Settings → Secrets and variables → Actions** and add `DOCKERHUB_TOKEN` as a repository secret. The Docker Hub namespace is fixed in the workflow as `valkoinenkissa/dynu-updater`.
4. Ensure the Docker Hub repository is public if users should be able to pull images without signing in.

Never paste the access token into a workflow file, `.env`, or this guide.

### Create and push a release tag

First merge and check out the commit you intend to release. Then create an annotated Git tag and push it:

```sh
git switch main
git pull --ff-only
git tag -a v1.0.0 -m "Release v1.0.0"
git push origin v1.0.0
```

A Git tag is a named pointer to a specific commit. Pushing a tag matching `v*.*.*` starts the workflow; CI validates it is a stable `vMAJOR.MINOR.PATCH` version, then builds and pushes the derived Docker tags. Check the Actions run and confirm the tags appear in Docker Hub. Do not reuse or move an existing version tag; create a new patch, minor, or major version instead.

Versioning guidance:

- Increment **patch** for backwards-compatible fixes (`1.0.0` → `1.0.1`).
- Increment **minor** for backwards-compatible features (`1.0.1` → `1.1.0`).
- Increment **major** for incompatible changes (`1.1.0` → `2.0.0`).

To inspect a published image with Docker Scout:

```sh
docker scout quickview valkoinenkissa/dynu-updater:1.0.0
docker scout cves valkoinenkissa/dynu-updater:1.0.0
```

Scout results describe known issues in the scanned image at that time; they are not a guarantee that the image is vulnerability-free. Review findings and update the Alpine base or packages when needed.

## Contribution checklist

- Keep changes focused and update the README when end-user behavior or configuration changes.
- Keep examples free of real hostnames or credentials that identify a live account.
- Run the applicable validation commands above and include their results in the pull request.
- Describe behavior changes and any manual testing performed.
- Do not publish an image from unreviewed changes.