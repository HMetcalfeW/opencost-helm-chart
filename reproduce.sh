#!/usr/bin/env bash
# Runs the chart's plugin install script in the chart's curl image, for
# opencost-helm-chart main and for PR #430, and saves what it prints.
#
# Usage: ./reproduce.sh before|after|tests|clean
#   before  main, at the commit the PR is based on
#   after   the PR
#   tests   the PR's unit tests, on main's chart and on the PR's chart
#   clean   delete src/ and out/
# Needs bash, git, helm, docker, and the helm-unittest plugin for "tests".
set -euo pipefail
cd "$(dirname "$0")"

REPO=https://github.com/opencost/opencost-helm-chart.git
BEFORE=a791bbab23ea9c76c2b10e1f5491827a572af24a
AFTER=92e601eb598889d2b1d729e98f329819f112866f
IMAGE=curlimages/curl:8.24.0@sha256:7e4453d5b75226300a567e6b7b865d8c0da503d1550bbf5cd57849d69c8d9d4c

fetch() { # before|after
  local sha=$BEFORE
  [ "$1" = after ] && sha=$AFTER
  [ -d "src/$1" ] && return
  git init -q "src/$1"
  git -C "src/$1" fetch -q --depth 1 "$REPO" "$sha"
  git -C "src/$1" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

# run <before|after> <case> <api: ok|fails> [helm options]
run() {
  local side=$1 name=$2 api=$3 dir
  shift 3
  dir=$PWD/out/$side/$name
  rm -rf "$dir" && mkdir -p "$dir/plugin"
  helm template demo "src/$side/charts/opencost" \
    --set plugins.enabled=true --set plugins.existingSecret=demo \
    --set 'plugins.install.plugins={datadog}' "$@" \
    --show-only templates/install-plugins.yaml |
    awk 'p; /install_plugins.sh: \|-/ {p=1}' | sed 's/^      //' >"$dir/install_plugins.sh"
  if [ "$api" = fails ]; then
    # Point the version lookup at a page that does not exist.
    sed -i.bak 's#releases/latest#releases/no-such-page#' "$dir/install_plugins.sh"
    rm "$dir/install_plugins.sh.bak"
  fi
  docker run --rm -u "$(id -u):$(id -g)" --entrypoint sh \
    -v "$dir/plugin:/opt/opencost/plugin" -v "$dir/install_plugins.sh:/install_plugins.sh:ro" \
    "$IMAGE" -c 'sh /install_plugins.sh; echo "exit code: $?"; cd /opt/opencost/plugin/bin && for f in *; do [ -f "$f" ] && sha256sum "$f"; done; true' \
    >"$dir/output.txt" 2>&1
  rm -rf "$dir/plugin"
  echo "--- $side, $name"
  grep -E '^\+ VER=|curl: |Could not|releases/|exit code|  datadog' "$dir/output.txt"
}

case "${1:-}" in
before | after)
  fetch "$1"
  echo "commit: $(git -C "src/$1" rev-parse HEAD)"
  run "$1" default ok
  run "$1" default-lookup-fails fails
  run "$1" latest ok --set-string plugins.version=
  run "$1" latest-lookup-fails fails --set-string plugins.version=
  ;;
tests)
  fetch before
  fetch after
  mkdir -p out/tests
  rm -rf src/before-with-tests
  cp -R src/before src/before-with-tests
  cp src/after/charts/opencost/tests/plugins_test.yaml src/before-with-tests/charts/opencost/tests/
  for side in before-with-tests after; do
    echo "--- $side"
    helm unittest "src/$side/charts/opencost" -f tests/plugins_test.yaml >"out/tests/$side.txt" 2>&1 || true
    grep -E '^Tests:|^[[:space:]]+- should' "out/tests/$side.txt"
  done
  ;;
clean) rm -rf src out ;;
*)
  sed -n '2,11s/^# \{0,1\}//p' "$0"
  exit 1
  ;;
esac
