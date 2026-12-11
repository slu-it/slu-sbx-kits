# syntax=docker/dockerfile:1
FROM debian:trixie-slim AS build
# RUST_VERSION is supplied by the kit descriptor (arg rust_version).
ARG RUST_VERSION
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*
COPY files/ /out/

# Install rustup and the toolchain with the same helper the agent uses at
# runtime, so every image build exercises it. Everything lands at its final
# path under /opt/rust. Link rustup and its proxies (cargo, rustc, rustfmt,
# ...) into /usr/local/bin: /usr/local/bin precedes /usr/bin on the
# workload's PATH, so they win over any distribution Rust, and rustup
# switches toolchains behind them. /opt/rust belongs to the agent (uid 1000),
# so that needs no root.
ENV RUSTUP_HOME=/opt/rust/rustup CARGO_HOME=/opt/rust/cargo
RUN set -eu; \
    SLU_KIT_BUILD=1 /out/usr/local/bin/slu-rust-install "$RUST_VERSION"; \
    rm -rf /opt/rust/rustup/downloads/* /opt/rust/rustup/tmp/*; \
    mkdir -p /out/opt /out/usr/local/bin; \
    cp -a /opt/rust /out/opt/rust; \
    for f in /opt/rust/cargo/bin/*; do \
      n="$(basename "$f")"; \
      ln -s "/opt/rust/cargo/bin/$n" "/out/usr/local/bin/$n"; \
    done; \
    chown -R 1000:1000 /out/opt/rust; \
    /opt/rust/cargo/bin/rustup default; \
    /opt/rust/cargo/bin/rustc --version; \
    /opt/rust/cargo/bin/cargo --version

FROM scratch
COPY --from=build /out/ /
ENV RUSTUP_HOME=/opt/rust/rustup
ENV CARGO_HOME=/opt/rust/cargo
ENV PATH=/opt/rust/cargo/bin:$PATH
