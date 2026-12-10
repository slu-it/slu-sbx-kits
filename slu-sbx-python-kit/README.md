# slu-sbx-python-kit

Docker Sandboxes v3 mixin that adds a uv-managed CPython
([python-build-standalone](https://github.com/astral-sh/python-build-standalone)) and
[uv](https://docs.astral.sh/uv/).

```console
$ sbx run claude --kit ghcr.io/slu-it/slu-sbx-python-kit:3.13
```

| Arg | Default | Accepted values |
|---|---|---|
| `python_version` | `3.14` | A minor line (`3.12`, `3.13`, `3.14`; resolves to its latest release) or an exact version (`3.13.9`). |
| `uv_version` | `0.13.14` | A uv release (`0.13.14`) or minor line (`0.13`), as tagged on `ghcr.io/astral-sh/uv`. |

Published tags: `3.12`, `3.13`, `3.14` (= `latest`), each with the default uv. Use the Git source
or a local directory with `--kit-arg` for other combinations (see the
[repository README](../README.md)).

## What it does

- Copies `uv` and `uvx` from `ghcr.io/astral-sh/uv:<uv_version>` into `/usr/local/bin`.
- Runs `uv python install <python_version>` into `/opt/uv-python` and sets
  `UV_PYTHON_INSTALL_DIR=/opt/uv-python`, so uv in the sandbox finds and prefers this
  interpreter. The directory belongs to the `agent` user, who can install more versions.
- Links `python`, `python3` and `python3.X` into `/usr/local/bin`, so they take precedence over a
  distribution Python in `/usr/bin`.
- **Runtime network access:** PyPI (`pypi.org`, `files.pythonhosted.org`). TLS through the
  sandbox proxy works through `SSL_CERT_FILE`, which the sandbox sets.
