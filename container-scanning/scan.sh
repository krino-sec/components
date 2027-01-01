#!/usr/bin/env bash
# Writes Trivy's report on an image and the image's SBOM to a new directory, and gives its path as
# the step's `directory` output.
#
# Docker fetches the image, so Trivy never sees a registry's credentials. Trivy then has the network
# only while it downloads its databases, and the image only once it has no network.
set -euo pipefail

fail() {
  echo "::error::$1"
  exit 1
}

[ "$(uname -s)" = Linux ] || fail "Krino's container scan needs a Linux runner"
command -v docker > /dev/null || fail "Krino's container scan needs a runner with Docker"
# It becomes part of a mount below, so it can only hold what an image's name can.
[[ "$KRINO_IMAGE" =~ ^[A-Za-z0-9][A-Za-z0-9._/:@-]*$ && "$KRINO_IMAGE" != *..* ]] ||
  fail "The image input isn't the name of an image"

trivy=$(sed -n 's/^FROM //p' "$(dirname "${BASH_SOURCE[0]}")/Dockerfile")
output=$(mktemp -d "$RUNNER_TEMP/krino-scan.XXXXXX")
work=$(mktemp -d "$RUNNER_TEMP/krino-work.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir "$work/tmp"
# Kept for the job's other scans. Trivy downloads a database again once it is out of date.
cache="$RUNNER_TEMP/krino-trivy"
mkdir -p "$cache"

if docker image inspect "$KRINO_IMAGE" > /dev/null 2>&1; then
  echo "Scanning $KRINO_IMAGE from this runner's Docker"
else
  echo "Scanning $KRINO_IMAGE from its registry"
  docker pull --quiet "$KRINO_IMAGE" > /dev/null || fail "Docker can't pull $KRINO_IMAGE"
fi
id=$(docker image inspect --format '{{.Id}}' "$KRINO_IMAGE")

# The name the report gives the image. Krino needs the digest to know which build was scanned, and
# Docker knows it once the image has been pushed or pulled.
name=$KRINO_IMAGE
host=${name%%/*}
if [[ "$name" != */* || ! ("$host" == *[.:]* || "$host" == localhost) ]]; then
  echo "::warning::$name names no registry, so Krino can't tell which image was scanned"
elif [[ "$name" != *@* ]]; then
  repository=$name
  [[ "${name##*/}" != *:* ]] || repository=${name%:*}
  # Docker leaves its own registry out of a name.
  repository=${repository#docker.io/}
  repository=${repository#library/}
  while read -r pushed; do
    if [ "${pushed%@*}" = "$repository" ]; then
      name=$name@${pushed#*@}
      break
    fi
  done < <(docker image inspect --format '{{range .RepoDigests}}{{println .}}{{end}}' "$id")
fi

run_trivy() {
  local network=$1
  shift
  docker run --rm --quiet \
    --network "$network" --read-only --cap-drop ALL --security-opt no-new-privileges \
    --user "$(id -u):$(id -g)" --workdir /scan \
    --mount "type=bind,source=$work/tmp,target=/tmp" \
    --mount "type=bind,source=$cache,target=/cache" \
    "${mounts[@]}" "$trivy" "$@"
}

download() {
  local mounts=()
  run_trivy bridge image --cache-dir /cache --no-progress "$@" ||
    fail "Trivy can't download its database"
}

# No setting here may drop a finding. The container gets none of the job's environment and none of
# the repository's files, so neither TRIVY_* variables nor a .trivyignore can either.
scan() {
  # Trivy takes the image's name from the file's path.
  local mounts=(
    --mount "type=bind,source=$work/image.tar,target=/scan/$name,readonly"
    --mount "type=bind,source=$output,target=/output"
  )
  run_trivy none image --cache-dir /cache --no-progress \
    --skip-db-update --skip-java-db-update --offline-scan \
    --scanners vuln --list-all-pkgs --format json --output /output/trivy.json --input "$name"
}

download --download-db-only ${KRINO_DB_REPOSITORY:+--db-repository "$KRINO_DB_REPOSITORY"}
docker image save --output "$work/image.tar" "$id"
if ! scan 2> "$work/log"; then
  # It is large, and only an image with Java archives needs it. Trivy stops when it is missing.
  grep -q '\[javadb\]' "$work/log" || { cat "$work/log"; fail "Trivy can't scan $KRINO_IMAGE"; }
  download --download-java-db-only \
    ${KRINO_JAVA_DB_REPOSITORY:+--java-db-repository "$KRINO_JAVA_DB_REPOSITORY"}
  scan 2> "$work/log" || { cat "$work/log"; fail "Trivy can't scan $KRINO_IMAGE"; }
fi
cat "$work/log"

# From the report, so the two can't disagree.
mounts=(--mount "type=bind,source=$output,target=/output")
run_trivy none convert --format cyclonedx --output /output/sbom.cdx.json /output/trivy.json \
  2> "$work/log" || { cat "$work/log"; fail "Trivy can't write the SBOM"; }

echo "directory=$output" >> "$GITHUB_OUTPUT"
