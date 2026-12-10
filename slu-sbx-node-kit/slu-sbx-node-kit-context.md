# Node.js + pnpm (slu-sbx-node-kit)

This sandbox has Node.js and pnpm installed by the `slu-sbx-node-kit` mixin.

- The active installation is `/opt/node/current`, a symlink to `/opt/node/<version>`. `node`,
  `npm`, `npx`, `corepack`, `pnpm` and `pnpx` in `/usr/local/bin` point there, so they take
  precedence over any distribution Node.js in `/usr/bin`.
- Check the active versions with `node --version` and `pnpm --version`.
- Prefer `pnpm` for projects with a `pnpm-lock.yaml`. A `packageManager` field in `package.json`
  may make pnpm download and use the pinned pnpm version instead of the installed one.
- `PNPM_HOME` is `/home/agent/.local/share/pnpm` and is on `PATH`, so `pnpm add --global` works.
- The sandbox allows the npm registry (`registry.npmjs.org`) and `nodejs.org`.

## Changing the Node.js or pnpm version

Use `slu-node-install` (no root needed). Run `slu-node-install --help` for details.

- `slu-node-install 22` installs the latest Node.js 22 release and makes it active.
  `slu-node-install 22.11.0` installs an exact version. The new installation gets the active
  pnpm version; add `--pnpm <version>` to choose another one.
- `slu-node-install --pnpm 10` installs pnpm 10 into the active Node.js.
- `slu-node-install --list` shows installed versions. `slu-node-install --use <version>`
  switches between them without downloading.
- Global packages installed with `npm install --global` go to the location the sandbox's
  npm configuration names. They may need reinstalling after switching Node.js versions.

Rules:

- Only change versions when the user asks for it, or when the project clearly requires a
  different version (e.g. `engines`, `.nvmrc`, `.node-version` or `packageManager` that the
  active version cannot satisfy). In that case, say which version you switched to and why.
- Don't switch versions to work around unrelated errors.
- Tell the user that the change is temporary: recreating the sandbox restores the versions that
  the kit ships. For a permanent change, they should use a different kit tag or `node_version` /
  `pnpm_version`.
