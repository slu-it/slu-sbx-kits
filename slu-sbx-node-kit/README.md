# slu-sbx-node-kit

Docker Sandboxes v3 mixin that adds [Node.js](https://nodejs.org/), [pnpm](https://pnpm.io/) and
`slu-node-install` for switching versions inside the sandbox.

```console
$ sbx run claude --kit ghcr.io/slu-it/slu-sbx-node-kit:24
```

| Arg | Default | Accepted values |
|---|---|---|
| `node_version` | `24` | A major line (`22`, `24`; resolves to its latest release) or an exact version (`24.11.1`). |
| `pnpm_version` | `12` | A major line (`10`, `12`; resolves to its latest release) or an exact version (`12.28.0`). |

Published tags: `22`, `24` (= `latest`), each with the default pnpm. Use the Git source or a local
directory with `--kit-arg` for other combinations (see the [repository README](../README.md)).

## Switching versions inside a sandbox

```console
$ slu-node-install 22             # latest Node.js 22, keeps the active pnpm version
$ slu-node-install 22 --pnpm 10   # ... with pnpm 10
$ slu-node-install --pnpm 11      # another pnpm for the active Node.js
$ slu-node-install --list         # * marks the active installation
$ slu-node-install --use 24       # switch to an installed Node.js
$ slu-node-install --remove 22
```

No root is needed. Changes last until the sandbox is recreated.

## What it does

- Downloads the official `linux-x64`/`linux-arm64` tarball from nodejs.org, verifies it against
  the release's `SHASUMS256.txt`, and installs it to `/opt/node/<version>` (owned by the agent
  user). pnpm is installed into each Node.js installation with its npm. `/opt/node/current`
  points to the active installation.
- Links `node`, `npm`, `npx`, `corepack`, `pnpm` and `pnpx` into `/usr/local/bin` through
  `/opt/node/current`, so they take precedence over a distribution Node.js in `/usr/bin`.
- Sets `PNPM_HOME=/home/agent/.local/share/pnpm` and adds it to `PATH` for `pnpm add --global`.
- **Runtime network access:** `registry.npmjs.org` and `nodejs.org` (Node.js downloads and
  headers for native addons). TLS through the sandbox proxy works through
  `NODE_EXTRA_CA_CERTS`, which the sandbox sets.
- **Agent instructions:** [`slu-sbx-node-kit-context.md`](slu-sbx-node-kit-context.md) explains
  the setup and the helper, and asks the agent to switch versions only when asked or clearly
  needed.
