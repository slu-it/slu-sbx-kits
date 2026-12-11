# Rust (slu-sbx-rust-kit)

This sandbox has rustup with a Rust toolchain installed by the `slu-sbx-rust-kit` mixin, plus a C
toolchain for linking.

- rustup lives under `/opt/rust`: toolchains in `/opt/rust/rustup` (`RUSTUP_HOME`), the registry cache
  and `cargo install`ed tools in `/opt/rust/cargo` (`CARGO_HOME`, whose `bin` is on `PATH`). `cargo`,
  `rustc`, `rustup`, `rustfmt`, `cargo-clippy` and the other rustup proxies in `/usr/local/bin` run the
  default toolchain.
- Check the active toolchain with `rustup show` or `rustc --version`. The installed toolchains include
  clippy and rustfmt (`cargo clippy`, `cargo fmt`).
- A project's `rust-toolchain.toml` (or `rust-toolchain`) takes precedence over the default; rustup
  downloads the pinned toolchain on first use. Add components and targets with `rustup component add`
  / `rustup target add`.
- `gcc` (as `cc`), `libc6-dev`, `pkg-config` and `libssl-dev` are installed for linking and for `-sys`
  crates. If a crate needs another system library, install its `-dev` package with
  `sudo apt-get install`.
- The sandbox allows crates.io (`crates.io`, `index.crates.io`, `static.crates.io`) and Rust toolchain
  downloads (`static.rust-lang.org`).

## Changing the Rust toolchain

Use `slu-rust-install` (no root needed). Run `slu-rust-install --help` for details.

- `slu-rust-install 1.85` installs the latest Rust 1.85 release (with clippy and rustfmt) and makes it
  the default toolchain. Channels (`stable`, `beta`, `nightly`, `nightly-2026-12-01`) and exact
  versions (`1.85.1`) work too.
- `slu-rust-install --list` shows installed toolchains. `slu-rust-install --use <toolchain>` switches
  between them without downloading.
- A project that needs a specific toolchain doesn't need a global switch: `rust-toolchain.toml`
  covers it, and `cargo +<toolchain> …` runs a single command with another installed toolchain.

Rules:

- Only change the default toolchain when the user asks for it, or when the project clearly requires it
  (e.g. `rust-version` in `Cargo.toml` that the active toolchain cannot satisfy) and
  `rust-toolchain.toml` doesn't cover it. In that case, say which toolchain you switched to and why.
- Don't switch toolchains to work around unrelated errors.
- Tell the user that the change is temporary: recreating the sandbox restores the toolchain that the
  kit ships. For a permanent change, they should use a different kit tag or `rust_version`.
