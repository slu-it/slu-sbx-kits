# slu-sbx-kits

Custom [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) kits that add language
toolchains to any agent sandbox. Each kit is a v3 **mixin**: add it to a workload such as
`claude`, `codex` or `shell` with `--kit`.

| Kit | Installs | Args (default) | Published tags |
|---|---|---|---|
| [`slu-sbx-java-kit`](slu-sbx-java-kit/) | Eclipse Temurin JDK | `java_version` (`25`) | `21`, `25`, `latest` |
| [`slu-sbx-node-kit`](slu-sbx-node-kit/) | Node.js + pnpm | `node_version` (`24`), `pnpm_version` (`12`) | `22`, `24`, `latest` |
| [`slu-sbx-python-kit`](slu-sbx-python-kit/) | CPython (uv-managed) + uv | `python_version` (`3.14`), `uv_version` (`0.13.14`) | `3.12`, `3.13`, `3.14`, `latest` |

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

A sandbox keeps the kits it was created with. To change versions, create a sandbox with a
different `--name`.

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
`.github/scripts/smoke-test.sh <kit-dir> <ref> [name=value ...]`.

## Repository layout

```
<kit>/
  <kit>.yaml          kit descriptor (# syntax=docker/sandbox-kit:3)
  <kit>.dockerfile    build recipe; pairs with the descriptor by filename stem
  <kit>-context.md    instructions shown to the agent inside the sandbox
  matrix.json         CI: published variants (tags + args) and smoke-test commands
  README.md
.github/workflows/build-and-publish.yml
.github/scripts/smoke-test.sh
```

### Design notes

- **Mixins overlay the workload.** Each recipe builds in a Debian stage and ends in a
  `FROM scratch` stage, so only the toolchain's files (under `/opt/...`) ship.
- **Kit binaries take precedence.** The official workloads already ship distribution versions of
  Java, Node.js and Python in `/usr/bin`, and sbx appends a mixin's `PATH` entries *after* the
  workload's. Each kit therefore links its executables into `/usr/local/bin`, which comes before
  `/usr/bin`.
- **Proxy CA.** The sandbox proxy re-signs TLS traffic. Node.js, Python and uv trust it through
  `NODE_EXTRA_CA_CERTS` and `SSL_CERT_FILE`, which the sandbox sets. The Temurin JDK uses its own
  `cacerts`, so the Java kit imports the system bundle with a lifecycle install hook.
- **Network access.** Each kit allows the package registries its ecosystem needs at runtime
  (Maven Central and Gradle, the npm registry, PyPI). Organization and user policies still apply.

## CI/CD

[`build-and-publish.yml`](.github/workflows/build-and-publish.yml) discovers every
`<kit>/<kit>.yaml` and builds each variant in its `matrix.json` for both architectures. It
validates the result with `kit-tck`, smoke-tests it on `docker.io/sbx/shell`, and publishes it to
GHCR.

- **Push to `master`, weekly schedule, manual dispatch:** publish to `ghcr.io/<owner>/<kit>`. The
  weekly run rebuilds without cache to pick up new patch releases (e.g. Java 21.0.x, Node 24.x).
- **Pull requests:** same build, validation and smoke test, pushed to a throwaway local
  registry.

To publish a new runtime line, add a variant to the kit's `matrix.json`. To add a kit, create
`<kit>/<kit>.yaml` and `<kit>/matrix.json`; no workflow change is needed.

> **After the first publish:** GHCR creates new packages as **private**. Make each package
> public (*Package settings → Change visibility*), or configure registry credentials for sbx.
> Otherwise `sbx` cannot pull the kits.
