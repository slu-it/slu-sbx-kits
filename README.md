# slu-sbx-kits

Custom [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) kits that add language
toolchains to any agent sandbox. Each kit is a v3 **mixin**: add it to a workload such as
`claude`, `codex` or `shell` with `--kit`.

| Kit | Installs | Args (default) | Published tags |
|---|---|---|---|
| [`slu-sbx-java-kit`](slu-sbx-java-kit/) | Eclipse Temurin JDK | `java_version` (`25`) | `21`, `25`, `latest` |
| [`slu-sbx-node-kit`](slu-sbx-node-kit/) | Node.js + pnpm | `node_version` (`24`), `pnpm_version` (`12`) | `22`, `24`, `latest` |
| [`slu-sbx-python-kit`](slu-sbx-python-kit/) | CPython (uv-managed) + uv | `python_version` (`3.14`), `uv_version` (`0.13.14`) | `3.12`, `3.13`, `3.14`, `latest` |
| [`slu-sbx-rust-kit`](slu-sbx-rust-kit/) | rustup + Rust toolchain, C toolchain for linking | `rust_version` (`stable`) | `stable`, `latest` |

Each kit also ships a helper command (`slu-java-install`, `slu-node-install`,
`slu-python-install`, `slu-rust-install`) that switches versions inside a running sandbox. See
[Change versions inside a sandbox](#change-versions-inside-a-sandbox).

Images are published to `ghcr.io/slu-it/<kit>:<tag>` for `linux/amd64` and `linux/arm64`. Every
publish also gets an immutable `<tag>-<git-sha>` tag. Kits require sbx v0.45 or later (kit format
v3) and must be combined with a v3 workload; built-in agent names such as `claude` qualify.

## One-time setup

By default, sbx only loads remote kits from Docker Hub. Allow this repository's registry
namespace, plus the Git repository if you want to build kits from source:

```console
$ sbx settings set kit.allowedSources '["docker.io/","ghcr.io/slu-it/","github.com/slu-it/"]'
```

## Use a published kit

The tag selects the runtime version:

```console
$ sbx run claude --kit ghcr.io/slu-it/slu-sbx-java-kit:21
$ sbx run claude --kit ghcr.io/slu-it/slu-sbx-node-kit:24 --kit ghcr.io/slu-it/slu-sbx-python-kit:3.13
```

Published images have their versions baked in. Passing `--kit-arg` to a published image does
**not** change the installed version (see below).

## Choose any version (build from source)

When sbx builds a kit from a Git reference or a local directory, the kit args select the
versions. Use a full commit SHA for `ref`:

```console
$ sbx run claude \
    --kit "git+https://github.com/slu-it/slu-sbx-kits.git#ref=<COMMIT>&dir=slu-sbx-node-kit" \
    --kit-arg node_version=22.11.0 --kit-arg pnpm_version=10

$ git clone https://github.com/slu-it/slu-sbx-kits.git
$ sbx run claude --kit ./slu-sbx-kits/slu-sbx-java-kit --kit-arg java_version=17
```

Arg names are unique per kit, so one `--kit-arg` never affects another kit. To target a kit
explicitly, prefix the arg with its handle: `--kit-arg slu-sbx-node-kit.node_version=22`.

A sandbox keeps the kits it was created with. To change versions permanently, create a sandbox
with a different `--name`, or remove and recreate it. Restarting a sandbox, or publishing a new
image for a tag, doesn't update an existing sandbox.

## Change versions inside a sandbox

Each kit installs a helper that installs and switches versions without recreating the sandbox
and without root. The agent can run it too: each kit's agent instructions explain the helper
and when to use it (only when the user asks, or the project clearly needs another version).

```console
$ slu-java-install 21                 # latest Java 21 release, made active
$ slu-java-install --list             # installed JDKs, * marks the active one
$ slu-node-install 22 --pnpm 10       # Node.js 22 with pnpm 10
$ slu-python-install 3.12 --uv latest # Python 3.12 (also uv's default) and the latest uv
$ slu-rust-install 1.85               # Rust 1.85 as rustup's default toolchain
```

Each helper keeps one directory per installed version and points a `current` symlink at the
active one (`/opt/java/current` is `JAVA_HOME`). The tools in `/usr/local/bin` resolve through
that symlink, so a switch takes effect for new processes immediately. Run `<helper> --help` for
all options (`--use`, `--list`, `--remove`, …). `slu-rust-install` wraps rustup, which keeps the
toolchains under `/opt/rust/rustup` and switches them behind its proxies.

Changes made with a helper last until the sandbox is **recreated**, which restores the versions
the kit image ships. Downloads are checksum-verified. Each kit's network policy allows its
download hosts:

| Helper | Downloads from |
|---|---|
| `slu-java-install` | Adoptium releases on GitHub (`github.com/adoptium/**`) |
| `slu-node-install` | `nodejs.org`, pnpm from `registry.npmjs.org` |
| `slu-python-install` | Pythons from `releases.astral.sh`, uv from GitHub (`github.com/astral-sh/**`) |
| `slu-rust-install` | rustup and toolchains from `static.rust-lang.org` |

GitHub release downloads redirect to `release-assets.githubusercontent.com` /
`objects.githubusercontent.com`, which the kits allow for `GET`/`HEAD` only. Local sandboxes
enforce the `github.com` path restriction; cloud sandboxes enforce the host only.

## Build locally

Kits are built with Docker Buildx and a **container** builder. The classic image store can drop
the manifest annotations that carry the kit descriptor. Pass the descriptor with `-f` and the
kit directory as the context. Kit args are passed by name with `--build-arg`:

```console
$ docker buildx create --name kit-builder --driver docker-container
$ docker buildx build --builder kit-builder slu-sbx-java-kit \
    -f slu-sbx-java-kit/slu-sbx-java-kit.yaml \
    --build-arg java_version=21 \
    --platform linux/amd64,linux/arm64 --provenance=mode=min \
    -t ghcr.io/<owner>/slu-sbx-java-kit:21 --push
```

Check conformance with [`kit-tck`](https://github.com/docker/sandbox-kit-spec/releases)
(`kit-tck validate <ref>`). Smoke-test a published image on Docker's `shell` workload with
`.github/scripts/smoke-test.sh <kit-dir> <ref> [name=value ...]`, which runs the kit's
`tests/smoke.sh` (version checks plus a round trip through the helper).

## Repository layout

```
<kit>/
  <kit>.yaml          kit descriptor (# syntax=docker/sandbox-kit:3)
  <kit>.dockerfile    build recipe; pairs with the descriptor by filename stem
  <kit>-context.md    instructions shown to the agent inside the sandbox
  files/              files copied into the image (the slu-*-install helper, …)
  tests/smoke.sh      smoke test, run as the agent user in the kit + a workload
  matrix.json         CI: published variants (tags + build args)
  README.md
.github/workflows/build-and-publish.yml
.github/scripts/smoke-test.sh   runs <kit>/tests/smoke.sh against a published image
```

### Design notes

- **Mixins overlay the workload.** Each recipe builds in a Debian stage and ends in a
  `FROM scratch` stage, so only the toolchain's files (under `/opt/...`) ship.
- **One install path.** The image build installs the default versions by running the same
  `slu-*-install` helper the agent uses later (with `SLU_KIT_BUILD=1`), so every build tests it.
  `/opt/java`, `/opt/node`, `/opt/uv` and `/opt/rust` belong to the agent (uid 1000), so
  switching needs no root.
- **Kit binaries take precedence.** The official workloads already ship distribution versions of
  Java, Node.js and Python in `/usr/bin`, and sbx appends a mixin's `PATH` entries *after* the
  workload's. Each kit therefore links its executables into `/usr/local/bin`, which comes before
  `/usr/bin`.
- **Proxy CA.** The sandbox proxy re-signs TLS traffic. Node.js, Python, uv, rustup and cargo
  trust it through `NODE_EXTRA_CA_CERTS` and `SSL_CERT_FILE`, which the sandbox sets. The Temurin
  JDK uses its own `cacerts`, so the Java kit imports the system bundle into every installed JDK
  with a lifecycle install hook (`slu-java-install --sync-truststore`). The helper does the same
  for JDKs it downloads later.
- **C toolchain for Rust.** The workloads ship no C compiler or linker, which rustc needs to link
  binaries. The Rust kit therefore has a root lifecycle install hook. When the sandbox is created,
  the hook installs `gcc`, `libc6-dev`, `pkg-config` and `libssl-dev` from the workload's own apt
  repositories. Copying these into the mixin instead would bypass the workload's package database.
- **Network access.** Each kit allows the package registries its ecosystem needs at runtime
  (Maven Central and Gradle, the npm registry, PyPI, crates.io) plus its helper's download hosts.
  Organization and user policies still apply.

## CI/CD

[`build-and-publish.yml`](.github/workflows/build-and-publish.yml) discovers every
`<kit>/<kit>.yaml` and builds each variant in its `matrix.json` for both architectures. It
validates the result with `kit-tck`, smoke-tests it on `docker.io/sbx/shell` (including a
version switch with the kit's helper), and publishes it to GHCR.

- **Push to `master`, weekly schedule, manual dispatch:** publish to `ghcr.io/<owner>/<kit>`. The
  weekly run rebuilds without cache to pick up new patch releases (e.g. Java 21.0.x, Node 24.x).
- **Pull requests:** same build, validation and smoke test, pushed to a throwaway local
  registry.

To publish a new runtime line, add a variant to the kit's `matrix.json`. To add a kit, create
`<kit>/<kit>.yaml`, `<kit>/matrix.json` and `<kit>/tests/smoke.sh`; no workflow change is
needed.

> **After the first publish:** GHCR creates new packages as **private**. Make each package
> public (*Package settings → Change visibility*), or configure registry credentials for sbx.
> Otherwise `sbx` cannot pull the kits.
