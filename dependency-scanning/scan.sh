#!/usr/bin/env bash
# Writes an SBOM for each lockfile in the workspace to a new directory, and gives its path as the
# step's `directory` output.
set -euo pipefail

fail() {
  echo "::error::$1"
  exit 1
}

[ "$(uname -s)" = Linux ] || fail "Krino's dependency scan needs a Linux runner"
command -v docker > /dev/null || fail "Krino's dependency scan needs a runner with Docker"
# An empty SBOM would make every earlier finding look fixed.
[ -n "$(ls -A "$GITHUB_WORKSPACE")" ] || fail "The workspace is empty. Run actions/checkout first"

image=$(sed -n 's/^FROM //p' "$(dirname "${BASH_SOURCE[0]}")/Dockerfile")
output=$(mktemp -d "$RUNNER_TEMP/krino-sboms.XXXXXX")

# The repository isn't trusted, so the scan gets no network, no token and no way to change it.
docker run --rm --quiet \
  --network none --read-only --tmpfs /tmp --cap-drop ALL --security-opt no-new-privileges \
  --user "$(id -u):$(id -g)" --env GITHUB_ACTIONS \
  --mount "type=bind,source=$GITHUB_WORKSPACE,target=/repository,readonly" \
  --mount "type=bind,source=$output,target=/output" \
  --workdir /repository \
  "$image" krino-dependency-scanner --output /output

echo "directory=$output" >> "$GITHUB_OUTPUT"
