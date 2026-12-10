# slu-sbx-java-kit

Docker Sandboxes v3 mixin that adds an [Eclipse Temurin](https://adoptium.net/) JDK.

```console
$ sbx run claude --kit ghcr.io/slu-it/slu-sbx-java-kit:21
```

| Arg | Default | Accepted values |
|---|---|---|
| `java_version` | `25` | A Java feature release, e.g. `17`, `21`, `25`. The latest patch release of that line is installed. |

Published tags: `21`, `25` (= `latest`). Use the Git source or a local directory with
`--kit-arg java_version=<n>` for other releases (see the [repository README](../README.md)).

## What it does

- Copies `/opt/java/openjdk` from `eclipse-temurin:<java_version>-jdk` and sets
  `JAVA_HOME=/opt/java/openjdk`.
- Links every JDK executable into `/usr/local/bin`, so it takes precedence over a distribution
  JDK in `/usr/bin` (the `claude` workload ships OpenJDK 25).
- **Install hook:** imports `/etc/ssl/certs/ca-certificates.crt` into the JDK's `cacerts` with
  [`SyncTrustStore.java`](files/usr/local/lib/slu-sbx-java-kit/SyncTrustStore.java). Temurin
  doesn't read the system trust store, and without this step HTTPS through the sandbox proxy fails
  with `PKIX path building failed`.
- **Runtime network access:** Maven Central (`repo.maven.apache.org`, `repo1.maven.org`) and
  Gradle (`services.gradle.org`, `downloads.gradle.org`, `plugins.gradle.org`,
  `plugins-artifacts.gradle.org`).

No build tool is installed. Projects are expected to use their Maven or Gradle wrapper.
