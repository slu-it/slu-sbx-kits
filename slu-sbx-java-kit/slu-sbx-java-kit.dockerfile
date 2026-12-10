# syntax=docker/dockerfile:1
FROM debian:trixie-slim AS build
# JAVA_VERSION is supplied by the kit descriptor (arg java_version).
ARG JAVA_VERSION
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*
COPY files/ /out/

# Install the JDK with the same helper the agent uses at runtime, so every
# image build exercises it. Link every JDK tool into /usr/local/bin through
# /opt/java/current: /usr/local/bin precedes /usr/bin on the workload's PATH,
# so this JDK wins over any distribution JDK, and the helper can switch JDKs
# by retargeting one symlink. /opt/java belongs to the agent (uid 1000), so
# that needs no root.
RUN set -eu; \
    SLU_KIT_BUILD=1 /out/usr/local/bin/slu-java-install "$JAVA_VERSION"; \
    mkdir -p /out/opt /out/usr/local/bin; \
    cp -a /opt/java /out/opt/java; \
    for f in /opt/java/current/bin/*; do \
      n="$(basename "$f")"; \
      ln -s "/opt/java/current/bin/$n" "/out/usr/local/bin/$n"; \
    done; \
    chown -R 1000:1000 /out/opt/java; \
    /out/opt/java/current/bin/java -version

FROM scratch
COPY --from=build /out/ /
ENV JAVA_HOME=/opt/java/current
