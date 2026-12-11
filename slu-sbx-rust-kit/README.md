# slu-sbx-rust-kit

Docker Sandboxes v3 mixin that adds [rustup](https://rustup.rs/) with a Rust toolchain (cargo, rustc,
clippy, rustfmt), a C toolchain for linking, and `slu-rust-install` for switching toolchains inside
the sandbox.

```console
$ sbx run claude --kit ghcr.io/slu-it/slu-sbx-rust-kit:stable
```

| Arg | Default | Accepted values |
|---|---|---|
| `rust_version` | `stable` | A channel (`stable`, `beta`, `nightly`, `nightly-2026-12-01`), a minor line (`1.85`; resolves to its latest release) or an exact version (`1.85.1`). |

Published tags: `stable` (= `latest`). The weekly rebuild picks up new stable releases. Use the Git
source or a local directory with `--kit-arg` for other toolchains (see the
[repository README](../README.md)).

## Switching toolchains inside a sandbox

```console
$ slu-rust-install 1.85            # latest Rust 1.85, made the default toolchain
$ slu-rust-install nightly         # current nightly
$ slu-rust-install --list          # * marks the default toolchain
$ slu-rust-install --use stable    # switch to an installed toolchain
$ slu-rust-install --remove 1.85
```

No root is needed. Changes last until the sandbox is recreated. `rustup` works directly too, and
projects that pin a toolchain in `rust-toolchain.toml` get it from rustup automatically.

## What it does

- Downloads `rustup-init` from `static.rust-lang.org` (checksum-verified) and installs rustup with
  `RUSTUP_HOME=/opt/rust/rustup` and `CARGO_HOME=/opt/rust/cargo`, owned by the agent user. The kit's
  toolchain is installed with rustup's minimal profile plus clippy and rustfmt. Toolchains that rustup
  installs on its own, for example for a `rust-toolchain.toml`, use rustup's default profile.
- Links rustup and its proxies (`cargo`, `rustc`, `rustfmt`, `cargo-clippy`, …) into
  `/usr/local/bin`, so they take precedence over a distribution Rust in `/usr/bin`. It also adds
  `/opt/rust/cargo/bin` to `PATH` for tools installed with `cargo install`.
- **C toolchain:** the workloads ship no C compiler or linker, which rustc needs to link binaries.
  A lifecycle install hook runs as root once, when the sandbox is created. It installs `gcc`,
  `libc6-dev`, `pkg-config` and `libssl-dev` from the workload's apt repositories
  (`/usr/local/lib/slu-sbx-rust-kit/install-build-tools`). This adds a little time to sandbox creation.
- **Network access:** at install time, the workload's apt repositories (`deb.debian.org`, `dhi.io`).
  At runtime, crates.io (`crates.io`, `index.crates.io`, `static.crates.io`) and toolchain
  downloads (`static.rust-lang.org`). TLS through the sandbox proxy works through `SSL_CERT_FILE`,
  which the sandbox sets.
- **Agent instructions:** [`slu-sbx-rust-kit-context.md`](slu-sbx-rust-kit-context.md) explains the
  setup and the helper, and asks the agent to switch toolchains only when asked or clearly needed.
