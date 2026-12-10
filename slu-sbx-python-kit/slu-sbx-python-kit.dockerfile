# syntax=docker/dockerfile:1
FROM debian:trixie-slim AS build
# PYTHON_VERSION and UV_VERSION are supplied by the kit descriptor
# (args python_version and uv_version).
ARG PYTHON_VERSION
ARG UV_VERSION
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*
COPY files/ /out/

# Install uv and Python with the same helper the agent uses at runtime, so
# every image build exercises it. Everything lands at its final path under
# /opt/uv, so absolute links uv creates stay valid in the published image.
# Link the tools into /usr/local/bin through the helper's "current" links:
# /usr/local/bin precedes /usr/bin on the workload's PATH, so they win over
# any distribution Python or uv, and the helper can switch versions by
# retargeting one symlink. python3.X points at its own installation so it
# keeps working after a switch. /opt/uv belongs to the agent (uid 1000), so
# none of that needs root.
RUN set -eu; \
    SLU_KIT_BUILD=1 /out/usr/local/bin/slu-python-install "$PYTHON_VERSION" --uv "$UV_VERSION"; \
    py_dir="$(readlink /opt/uv/python-current)"; \
    minor="$(/opt/uv/python-current/bin/python3 -c 'import sys; print("python%d.%d" % sys.version_info[:2])')"; \
    mkdir -p /out/opt /out/usr/local/bin; \
    cp -a /opt/uv /out/opt/uv; \
    for n in uv uvx; do ln -s "/opt/uv/current/$n" "/out/usr/local/bin/$n"; done; \
    for n in python python3; do ln -s /opt/uv/python-current/bin/python3 "/out/usr/local/bin/$n"; done; \
    ln -s "/opt/uv/$py_dir/bin/$minor" "/out/usr/local/bin/$minor"; \
    chown -R 1000:1000 /out/opt/uv; \
    /out/usr/local/bin/python3 --version; \
    /opt/uv/current/uv --version

FROM scratch
COPY --from=build /out/ /
ENV UV_PYTHON_INSTALL_DIR=/opt/uv/python
