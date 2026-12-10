# syntax=docker/dockerfile:1
# UV_VERSION and PYTHON_VERSION are supplied by the kit descriptor
# (args uv_version and python_version); the default here only mirrors the
# descriptor default.
ARG UV_VERSION=0.13.14
FROM ghcr.io/astral-sh/uv:${UV_VERSION} AS uv

FROM debian:trixie-slim AS build
ARG PYTHON_VERSION
COPY --from=uv /uv /uvx /usr/local/bin/

# Install the interpreter at its final path, so any absolute links uv creates
# inside the install directory stay valid in the published image. Link the
# interpreter into /usr/local/bin, which precedes /usr/bin on the workload's
# PATH, so it wins over any distribution Python. The install directory belongs
# to the agent (uid 1000) so it can add further Python versions with uv.
ENV UV_PYTHON_INSTALL_DIR=/opt/uv-python \
    UV_PYTHON_BIN_DIR=/tmp/uv-python-bin
RUN set -eu; \
    uv python install "$PYTHON_VERSION"; \
    py="$(uv python find --managed-python "$PYTHON_VERSION")"; \
    minor="$("$py" -c 'import sys; print("python%d.%d" % sys.version_info[:2])')"; \
    "$py" --version; \
    mkdir -p /out/opt /out/usr/local/bin; \
    cp -a /opt/uv-python /out/opt/uv-python; \
    cp -a /usr/local/bin/uv /usr/local/bin/uvx /out/usr/local/bin/; \
    for n in python python3 "$minor"; do ln -s "$py" "/out/usr/local/bin/$n"; done; \
    chown -R 1000:1000 /out/opt/uv-python

FROM scratch
COPY --from=build /out/ /
ENV UV_PYTHON_INSTALL_DIR=/opt/uv-python
