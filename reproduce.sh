#!/usr/bin/env bash
# Shows which curl and aws-sigv4-proxy images the chart uses, for
# opencost-helm-chart main and for PR #429, and saves what it prints.
#
# Usage: ./reproduce.sh before|after|registry|tests|clean
#   before    main, at the commit the PR is based on
#   after     the PR
#   registry  what the pinned tags and :latest point to today
#   tests     the PR's unit tests, on main's chart and on the PR's chart
#   clean     delete src/ and out/
# Needs bash, git, helm, docker buildx for "registry", and the helm-unittest
# plugin for "tests".
set -euo pipefail
cd "$(dirname "$0")"

REPO=https://github.com/opencost/opencost-helm-chart.git
BEFORE=a791bbab23ea9c76c2b10e1f5491827a572af24a
AFTER=8c40042bc401bc2d7343b51d89e46c43cf079bfb

fetch() { # before|after
  local sha=$BEFORE
  [ "$1" = after ] && sha=$AFTER
  [ -d "src/$1" ] && return
  git init -q "src/$1"
  git -C "src/$1" fetch -q --depth 1 "$REPO" "$sha"
  git -C "src/$1" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

case "${1:-}" in
before | after)
  fetch "$1"
  mkdir -p "out/$1"
  helm template demo "src/$1/charts/opencost" \
    --set plugins.enabled=true --set plugins.existingSecret=demo \
    --set opencost.prometheus.amp.enabled=true \
    --set opencost.prometheus.internal.enabled=false \
    --show-only templates/deployment.yaml >"out/$1/deployment.yaml"
  {
    echo "commit: $(git -C "src/$1" rev-parse HEAD)"
    grep -E 'image: ' "out/$1/deployment.yaml" | sed 's/^ *//' | sort -u
  } | tee "out/$1/images.txt"
  ;;
registry)
  mkdir -p out
  {
    date -u '+checked: %Y-%m-%dT%H:%M:%SZ'
    for image in curlimages/curl:8.24.0 curlimages/curl:latest \
      public.ecr.aws/aws-observability/aws-sigv4-proxy:1.13.1 \
      public.ecr.aws/aws-observability/aws-sigv4-proxy:latest; do
      # An image index's digest is the SHA-256 of the index itself.
      digest=$(docker buildx imagetools inspect --raw "$image" | shasum -a 256 | cut -d' ' -f1)
      echo "$image sha256:$digest"
    done
  } | tee out/registry.txt
  ;;
tests)
  fetch before
  fetch after
  mkdir -p out/tests
  rm -rf src/before-with-tests
  cp -R src/before src/before-with-tests
  cp src/after/charts/opencost/tests/image_pins_test.yaml src/before-with-tests/charts/opencost/tests/
  for side in before-with-tests after; do
    echo "--- $side"
    helm unittest "src/$side/charts/opencost" -f tests/image_pins_test.yaml >"out/tests/$side.txt" 2>&1 || true
    grep -E '^Tests:|^[[:space:]]+- pins' "out/tests/$side.txt"
  done
  ;;
clean) rm -rf src out ;;
*)
  sed -n '2,12s/^# \{0,1\}//p' "$0"
  exit 1
  ;;
esac
