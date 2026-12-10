# Node.js + pnpm (slu-sbx-node-kit)

This sandbox has Node.js and pnpm installed by the `slu-sbx-node-kit` mixin.

- Node.js lives in `/opt/node`. `node`, `npm`, `npx`, `corepack`, `pnpm` and `pnpx` are linked into
  `/usr/local/bin`, so they take precedence over any distribution Node.js in `/usr/bin`.
- Check the installed versions with `node --version` and `pnpm --version`.
- Prefer `pnpm` for projects with a `pnpm-lock.yaml`. A `packageManager` field in `package.json`
  may make pnpm download and use the pinned pnpm version instead of the installed one.
- `PNPM_HOME` is `/home/agent/.local/share/pnpm` and is on `PATH`, so `pnpm add --global` works.
- The sandbox allows the npm registry (`registry.npmjs.org`) and `nodejs.org` (for native addon
  headers).
