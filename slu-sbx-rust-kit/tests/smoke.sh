#!/usr/bin/env bash
# Smoke test for slu-sbx-rust-kit. Runs as the agent user in the kit overlaid
# on a workload image (see .github/scripts/smoke-test.sh); the kit args the
# image was built with are exported as environment variables.
set -euo pipefail
: "${rust_version:?}"

expect_default() {
  rustup default | grep -Eq "^$1-" || { rustup default; echo "expected default toolchain $1" >&2; exit 1; }
}

echo "--- C toolchain (install hook, run here as sudo) is idempotent"
sudo /usr/local/lib/slu-sbx-rust-kit/install-build-tools
sudo /usr/local/lib/slu-sbx-rust-kit/install-build-tools | grep -q 'already installed'
cc --version | head -n1
pkg-config --modversion openssl

echo "--- Rust toolchain shipped by the kit"
rustup --version 2>/dev/null
rustc --version
cargo --version
rustfmt --version
cargo clippy --version
expect_default "$rust_version"
test "$RUSTUP_HOME" = /opt/rust/rustup
test "$CARGO_HOME" = /opt/rust/cargo
test "$(readlink -f "$(command -v rustc)")" = "$(readlink -f /opt/rust/cargo/bin/rustc)"
tmp_dir="$(mktemp -d)"
(
  cd "$tmp_dir"
  cargo new -q --vcs none hello
  cd hello
  cargo run -q | grep -q 'Hello, world!'
  cargo clippy -q -- -D warnings
  cargo fmt --check
)

echo "--- switch toolchain and back"
other="$(case "$rust_version" in 1.85*) echo 1.84 ;; *) echo 1.85 ;; esac)"
slu-rust-install "$other"
expect_default "$other"
rustc --version | grep -q "^rustc $other\."
cargo clippy --version
(cd "$tmp_dir/hello" && cargo run -q | grep -q 'Hello, world!')
slu-rust-install --list
slu-rust-install --use "$rust_version"
expect_default "$rust_version"
slu-rust-install --remove "$other"
test "$(slu-rust-install --list | wc -l)" -eq 1
