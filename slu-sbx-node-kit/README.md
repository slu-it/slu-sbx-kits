# slu-sbx-node-kit

Docker Sandboxes v3 mixin that adds [Node.js](https://nodejs.org/) and [pnpm](https://pnpm.io/).

```console
$ sbx run claude --kit ghcr.io/slu-it/slu-sbx-node-kit:24
```

| Arg | Default | Accepted values |
|---|---|---|
| `node_version` | `24` | A major line (`22`, `24`; resolves to its latest release) or an exact version (`24.11.1`). |
| `pnpm_version` | `12` | A major line (`10`, `12`; resolves to its latest release) or an exact version (`12.28.0`). |

Published tags: `22`, `24` (= `latest`), each with the default pnpm. Use the Git source or a local
directory with `--kit-arg` for other combinations (see the [repository README](../README.md)).

## What it does

- Downloads the official `linux-x64`/`linux-arm64` tarball from nodejs.org, verifies it against
  the release's `SHASUMS256.txt`, and installs it to `/opt/node`. pnpm is installed into the same
  prefix with npm.
- Links `node`, `npm`, `npx`, `corepack`, `pnpm` and `pnpx` into `/usr/local/bin`, so they take
  precedence over a distribution Node.js in `/usr/bin`. `/opt/node` belongs to the `agent` user.
- Sets `PNPM_HOME=/home/agent/.local/share/pnpm` and adds it to `PATH` for `pnpm add --global`.
- **Runtime network access:** `registry.npmjs.org` and `nodejs.org` (headers for native addons).
  TLS through the sandbox proxy works through `NODE_EXTRA_CA_CERTS`, which the sandbox sets.
