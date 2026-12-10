#!/usr/bin/env bash
# Smoke-tests a published kit image by overlaying it onto a v3 workload image
# and running the checks declared in <kit>/matrix.json.
#
# This approximates what Docker Sandboxes does at sandbox creation (mixin
# layers on top of the workload, mixin ENV merged with PATH appended). It does
# not run lifecycle hooks or apply network policy; "smoke_root" covers what a
# kit's install hooks do.
#
# usage: smoke-test.sh <kit-dir> <image-ref> [name=value ...]
#   name=value  kit args the image was built with; exported to the checks.
#
# env:
#   SMOKE_BASE  workload image to overlay onto (default docker.io/sbx/shell:1.0.0)
set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "usage: $0 <kit-dir> <image-ref> [name=value ...]" >&2
  exit 2
fi
kit="${1%/}"
ref="$2"
shift 2
base="${SMOKE_BASE:-docker.io/sbx/shell:1.0.0}"
matrix="$kit/matrix.json"

smoke="$(jq -r '.smoke // empty' "$matrix")"
smoke_root="$(jq -r '.smoke_root // empty' "$matrix")"
if [ -z "$smoke" ]; then
  echo "no smoke command in $matrix" >&2
  exit 1
fi

env_args=()
for kv in "$@"; do
  env_args+=(-e "$kv")
done

# The mixin's own image config (ENV) is merged the way sbx merges it: plain
# variables are set, PATH elements are appended after the workload's PATH.
config="$(docker buildx imagetools inspect "$ref" --format '{{json .Image}}')"
mixin_env="$(jq -r 'if has("config") then .config.Env else (to_entries[0].value.config.Env) end // [] | .[]' <<<"$config")"
path_suffix=""
while IFS= read -r line; do
  [ -n "$line" ] || continue
  case "$line" in
    PATH=*) path_suffix="${line#PATH=}" ;;
    *) env_args+=(-e "$line") ;;
  esac
done <<<"$mixin_env"

image="slu-sbx-smoke/$(basename "$kit"):$$"
docker buildx build --load --quiet -t "$image" - >/dev/null <<EOF
FROM $base
COPY --from=$ref / /
EOF
trap 'docker image rm -f "$image" >/dev/null 2>&1 || true' EXIT

base_path="$(docker image inspect "$image" --format '{{range .Config.Env}}{{println .}}{{end}}' | sed -n 's/^PATH=//p')"
for element in ${path_suffix//:/ }; do
  case ":$base_path:" in
    *":$element:"*) ;;
    *) base_path="$base_path:$element" ;;
  esac
done
env_args+=(-e "PATH=$base_path")

echo "::group::smoke ($kit as agent)"
docker run --rm --user agent "${env_args[@]}" --entrypoint bash "$image" -euo pipefail -c "$smoke"
echo "::endgroup::"

if [ -n "$smoke_root" ]; then
  echo "::group::smoke ($kit as root)"
  docker run --rm --user 0 "${env_args[@]}" --entrypoint bash "$image" -euo pipefail -c "$smoke_root"
  echo "::endgroup::"
fi

echo "smoke test passed: $ref"
