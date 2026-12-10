# slu-sbx-python-kit

Docker Sandboxes v3 mixin that adds a uv-managed CPython
([python-build-standalone](https://github.com/astral-sh/python-build-standalone)),
[uv](https://docs.astral.sh/uv/) and `slu-python-install` for switching versions inside the
sandbox.

```console
$ sbx run claude --kit ghcr.io/slu-it/slu-sbx-python-kit:3.13
```

| Arg | Default | Accepted values |
|---|---|---|
| `python_version` | `3.14` | A minor line (`3.12`, `3.13`, `3.14`; resolves to its latest release) or an exact version (`3.13.9`). |
| `uv_version` | `0.13.14` | An exact uv release (`0.13.14`). |

Published tags: `3.12`, `3.13`, `3.14` (= `latest`), each with the default uv. Use the Git source
or a local directory with `--kit-arg` for other combinations (see the
[repository README](../README.md)).

## Switching versions inside a sandbox

```console
$ slu-python-install 3.12          # latest Python 3.12, made active and uv's global default
$ slu-python-install 3.12.8        # exact version
$ slu-python-install --uv latest   # newest uv release (or an exact one, e.g. 0.14.0)
$ slu-python-install --list        # * marks the active Python and uv
$ slu-python-install --use 3.14    # switch to an installed Python
$ slu-python-install --remove 3.12
```

No root is needed. Changes last until the sandbox is recreated. Projects that pin a Python
(`.python-version`, `requires-python`) don't need a global switch, because uv downloads a
matching Python on its own.

## What it does

- Downloads uv from its GitHub release (checksum-verified) into `/opt/uv/versions/<version>`.
  `/opt/uv/current` points to the active release.
- Installs Python with `uv python install` into `/opt/uv/python` (`UV_PYTHON_INSTALL_DIR`), so uv
  in the sandbox finds and reuses it. `/opt/uv/python-current` points to the active Python.
  Everything under `/opt/uv` belongs to the agent user.
- Links `uv`, `uvx`, `python` and `python3` into `/usr/local/bin` through those links, plus
  `python3.X` for the shipped version. They take precedence over a distribution Python or uv in
  `/usr/bin`.
- **Runtime network access:** PyPI (`pypi.org`, `files.pythonhosted.org`), Python downloads
  (`releases.astral.sh`), and uv releases on GitHub (`GET`/`HEAD` on `github.com/astral-sh/**` and
  GitHub's release-asset hosts). TLS through the sandbox proxy works through `SSL_CERT_FILE`,
  which the sandbox sets.
- **Agent instructions:** [`slu-sbx-python-kit-context.md`](slu-sbx-python-kit-context.md)
  explains the setup and the helper, and asks the agent to switch versions only when asked or
  clearly needed.
