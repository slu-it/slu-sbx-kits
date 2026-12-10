# Python + uv (slu-sbx-python-kit)

This sandbox has a uv-managed CPython and uv installed by the `slu-sbx-python-kit` mixin.

- The interpreter lives under `/opt/uv-python` (`UV_PYTHON_INSTALL_DIR`). `python`, `python3`,
  `python3.X`, `uv` and `uvx` are linked into `/usr/local/bin`, so they take precedence over any
  distribution Python in `/usr/bin`.
- Check the installed versions with `python3 --version` and `uv --version`.
- Use uv for project work: `uv sync`, `uv run …`, `uv add …`, `uvx <tool>`. Create virtual
  environments with `uv venv` instead of installing packages into the interpreter (it is marked
  externally managed).
- The sandbox allows PyPI (`pypi.org`, `files.pythonhosted.org`). Downloading other Python
  versions with `uv python install` needs network access to GitHub release downloads, which this
  kit does not request.
