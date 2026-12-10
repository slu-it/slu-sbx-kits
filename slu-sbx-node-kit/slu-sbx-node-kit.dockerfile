# syntax=docker/dockerfile:1
FROM debian:trixie-slim AS build
# NODE_VERSION and PNPM_VERSION are supplied by the kit descriptor
# (args node_version and pnpm_version).
ARG NODE_VERSION
ARG PNPM_VERSION
ARG TARGETARCH
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl xz-utils \
    && rm -rf /var/lib/apt/lists/*

# Node.js: official tarball, verified against the release's SHASUMS256.txt. A
# bare major version resolves to the latest release of that line.
RUN set -eu; \
    case "$TARGETARCH" in \
      amd64) arch=x64 ;; \
      arm64) arch=arm64 ;; \
      *) echo "unsupported TARGETARCH: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    case "$NODE_VERSION" in \
      *.*) base="https://nodejs.org/dist/v${NODE_VERSION}" ;; \
      *)   base="https://nodejs.org/dist/latest-v${NODE_VERSION}.x" ;; \
    esac; \
    cd /tmp; \
    curl -fsSLO "$base/SHASUMS256.txt"; \
    file="$(grep -oE "node-v[0-9]+\.[0-9]+\.[0-9]+-linux-${arch}\.tar\.xz" SHASUMS256.txt | head -n1)"; \
    if [ -z "$file" ]; then echo "no Node.js tarball for ${NODE_VERSION} (${arch})" >&2; exit 1; fi; \
    curl -fsSLO "$base/$file"; \
    grep " ${file}\$" SHASUMS256.txt | sha256sum -c -; \
    mkdir -p /out/opt/node; \
    tar -xJf "$file" -C /out/opt/node --strip-components=1 --no-same-owner; \
    rm -f "$file" SHASUMS256.txt; \
    /out/opt/node/bin/node --version

# pnpm: installed into the Node.js prefix with the bundled npm.
RUN set -eu; \
    export PATH="/out/opt/node/bin:$PATH"; \
    npm install --global --prefix /out/opt/node --no-fund --no-audit "pnpm@${PNPM_VERSION}"; \
    pnpm --version; \
    rm -rf /root/.npm

# Link every executable into /usr/local/bin, which precedes /usr/bin on the
# workload's PATH, so this Node.js wins over any distribution Node.js. The
# prefix belongs to the agent (uid 1000) so global installs work at runtime.
RUN set -eu; \
    mkdir -p /out/usr/local/bin; \
    for f in /out/opt/node/bin/*; do \
      n="$(basename "$f")"; \
      ln -s "/opt/node/bin/$n" "/out/usr/local/bin/$n"; \
    done; \
    chown -R 1000:1000 /out/opt/node

FROM scratch
COPY --from=build /out/ /
ENV PNPM_HOME=/home/agent/.local/share/pnpm
ENV PATH=/home/agent/.local/share/pnpm:$PATH
