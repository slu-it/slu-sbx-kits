#!/usr/bin/env bash
# Smoke test for slu-sbx-node-kit. Runs as the agent user in the kit overlaid
# on a workload image (see .github/scripts/smoke-test.sh); the kit args the
# image was built with are exported as environment variables.
set -euo pipefail
: "${node_version:?}"

expect_node() {
  node --version | grep -Eq "^v$1(\.|$)" || { node --version; echo "expected Node.js $1" >&2; exit 1; }
}

echo "--- Node.js and pnpm shipped by the kit"
node --version
expect_node "$node_version"
npm --version
shipped_pnpm="$(pnpm --version)"
echo "pnpm $shipped_pnpm"
if [ -n "${pnpm_version:-}" ]; then
  echo "$shipped_pnpm" | grep -Eq "^${pnpm_version}(\.|$)"
fi
test "$(readlink -f "$(command -v node)")" = "$(readlink -f /opt/node/current/bin/node)"
tmp_dir="$(mktemp -d)"
(cd "$tmp_dir" && pnpm init >/dev/null && test -f package.json)

echo "--- switch Node.js (keeps pnpm), switch pnpm, switch back"
other="$([ "$node_version" = 22 ] && echo 24 || echo 22)"
slu-node-install "$other"
expect_node "$other"
test "$(pnpm --version)" = "$shipped_pnpm"
slu-node-install --pnpm 10
pnpm --version | grep -q '^10\.'
slu-node-install --list
slu-node-install --use "$node_version"
expect_node "$node_version"
test "$(pnpm --version)" = "$shipped_pnpm"
slu-node-install --remove "$other"
test "$(slu-node-install --list | wc -l)" -eq 1
