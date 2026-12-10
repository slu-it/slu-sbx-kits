#!/usr/bin/env bash
# Smoke test for slu-sbx-python-kit. Runs as the agent user in the kit
# overlaid on a workload image (see .github/scripts/smoke-test.sh); the kit
# args the image was built with are exported as environment variables.
set -euo pipefail
: "${python_version:?}"

expect_python() {
  python3 --version | grep -Eq "^Python $1(\.|$)" \
    || { python3 --version; echo "expected Python $1" >&2; exit 1; }
}

echo "--- Python and uv shipped by the kit"
python3 --version
python --version
expect_python "$python_version"
"python$(echo "$python_version" | cut -d. -f1,2)" --version
shipped_uv="$(uv --version | awk '{print $2}')"
echo "uv $shipped_uv"
if [ -n "${uv_version:-}" ]; then test "$shipped_uv" = "$uv_version"; fi
test "$(python3 -c 'import sys; print(sys.prefix)')" != /usr
uv python find --managed-python --no-project "$python_version"
tmp_dir="$(mktemp -d)"
(cd "$tmp_dir" && uv venv -q && .venv/bin/python -c 'import ssl, sqlite3, ctypes')

echo "--- switch Python (becomes uv's default), switch uv, switch back"
other="$(case "$python_version" in 3.13*) echo 3.12 ;; *) echo 3.13 ;; esac)"
slu-python-install "$other"
expect_python "$other"
tmp_dir="$(mktemp -d)"
(cd "$tmp_dir" && uv venv -q && .venv/bin/python --version | grep -q "^Python $other")
slu-python-install --uv 0.13.13
test "$(uv --version | awk '{print $2}')" = 0.13.13
slu-python-install --uv "$shipped_uv"
test "$(uv --version | awk '{print $2}')" = "$shipped_uv"
slu-python-install --list
slu-python-install --use "$python_version"
expect_python "$python_version"
slu-python-install --remove "$other"
