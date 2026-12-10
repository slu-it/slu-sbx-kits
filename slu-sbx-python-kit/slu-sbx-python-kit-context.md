# Python + uv (slu-sbx-python-kit)

This sandbox has a uv-managed CPython and uv installed by the `slu-sbx-python-kit` mixin.

- uv-managed Pythons live under `/opt/uv/python` (`UV_PYTHON_INSTALL_DIR`). `python` and
  `python3` in `/usr/local/bin` point to the active one (`/opt/uv/python-current`); `uv` and `uvx`
  point to the active uv release (`/opt/uv/current`). They take precedence over any distribution
  Python or uv in `/usr/bin`.
- Check the active versions with `python3 --version` and `uv --version`.
- Use uv for project work: `uv sync`, `uv run …`, `uv add …`, `uvx <tool>`. Create virtual
  environments with `uv venv` instead of installing packages into the interpreter (it is marked
  externally managed).
- The sandbox allows PyPI (`pypi.org`, `files.pythonhosted.org`) and uv's Python and uv release
  downloads.

## Changing the Python or uv version

Use `slu-python-install` (no root needed). Run `slu-python-install --help` for details.

- `slu-python-install 3.12` installs the latest Python 3.12 release, makes it the active
  `python`/`python3` and uv's global default (`uv python pin --global`).
  `slu-python-install 3.12.8` installs an exact version.
- `slu-python-install --uv 0.14.0` (or `--uv latest`) installs another uv release and makes it
  active.
- `slu-python-install --list` shows installed versions. `slu-python-install --use <version>`
  switches between installed Pythons without downloading.
- A project that needs a specific Python doesn't need a global switch: `uv` honors the project's
  `.python-version` / `requires-python` and downloads a matching Python itself.

Rules:

- Only change the active Python or uv when the user asks for it, or when the project clearly
  requires it and per-project pinning (`.python-version`, `requires-python`) doesn't cover it. In
  that case, say which version you switched to and why.
- Don't switch versions to work around unrelated errors.
- Tell the user that the change is temporary: recreating the sandbox restores the versions that
  the kit ships. For a permanent change, they should use a different kit tag or `python_version` /
  `uv_version`.
