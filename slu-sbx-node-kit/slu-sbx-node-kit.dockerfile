# syntax=docker/dockerfile:1
FROM debian:trixie-slim AS build
# NODE_VERSION and PNPM_VERSION are supplied by the kit descriptor
# (args node_version and pnpm_version).
ARG NODE_VERSION
ARG PNPM_VERSION
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*
COPY files/ /out/

# Install Node.js and pnpm with the same helper the agent uses at runtime, so
# every image build exercises it. Link every tool into /usr/local/bin through
# /opt/node/current: /usr/local/bin precedes /usr/bin on the workload's PATH,
# so this Node.js wins over any distribution Node.js, and the helper can
# switch versions by retargeting one symlink. /opt/node belongs to the agent
# (uid 1000), so that needs no root.
RUN set -eu; \
    SLU_KIT_BUILD=1 /out/usr/local/bin/slu-node-install "$NODE_VERSION" --pnpm "$PNPM_VERSION"; \
    rm -rf /root/.npm; \
    mkdir -p /out/opt /out/usr/local/bin; \
    cp -a /opt/node /out/opt/node; \
    for f in /opt/node/current/bin/*; do \
      n="$(basename "$f")"; \
      ln -s "/opt/node/current/bin/$n" "/out/usr/local/bin/$n"; \
    done; \
    chown -R 1000:1000 /out/opt/node; \
    /out/opt/node/current/bin/node --version

FROM scratch
COPY --from=build /out/ /
ENV PNPM_HOME=/home/agent/.local/share/pnpm
ENV PATH=/home/agent/.local/share/pnpm:$PATH
