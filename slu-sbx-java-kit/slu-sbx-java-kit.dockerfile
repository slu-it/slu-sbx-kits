# syntax=docker/dockerfile:1
# JAVA_VERSION is supplied by the kit descriptor (arg java_version); the
# default here only mirrors the descriptor default.
ARG JAVA_VERSION=25
FROM eclipse-temurin:${JAVA_VERSION}-jdk AS jdk

FROM debian:trixie-slim AS build
COPY --from=jdk /opt/java/openjdk /out/opt/java/openjdk
COPY files/ /out/
# Link every JDK executable into /usr/local/bin, which precedes /usr/bin on the
# workload's PATH, so this JDK wins over any distribution JDK in the workload.
RUN set -eu; \
    mkdir -p /out/usr/local/bin; \
    for f in /out/opt/java/openjdk/bin/*; do \
      n="$(basename "$f")"; \
      ln -s "/opt/java/openjdk/bin/$n" "/out/usr/local/bin/$n"; \
    done; \
    /out/opt/java/openjdk/bin/java -version

FROM scratch
COPY --from=build /out/ /
ENV JAVA_HOME=/opt/java/openjdk
