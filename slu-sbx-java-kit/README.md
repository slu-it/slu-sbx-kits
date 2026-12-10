# slu-sbx-java-kit

Docker Sandboxes v3 mixin that adds an [Eclipse Temurin](https://adoptium.net/) JDK and
`slu-java-install` for switching JDKs inside the sandbox.

```console
$ sbx run claude --kit ghcr.io/slu-it/slu-sbx-java-kit:21
```

| Arg | Default | Accepted values |
|---|---|---|
| `java_version` | `25` | A Java feature release, 11 or later, e.g. `17`, `21`, `25`. The latest release of that line is installed. |

Published tags: `21`, `25` (= `latest`). Use the Git source or a local directory with
`--kit-arg java_version=<n>` for other releases (see the [repository README](../README.md)).

## Switching JDKs inside a sandbox

```console
$ slu-java-install 21           # latest Java 21 release, made active
$ slu-java-install 21.0.5+11    # exact Temurin release
$ slu-java-install --list       # * marks the active JDK
$ slu-java-install --use 25     # switch to an installed JDK (unique prefix is enough)
$ slu-java-install --remove 21.0.5+11
```

No root is needed. Restart long-running JVMs (e.g. `./gradlew --stop`) after switching. Changes
last until the sandbox is recreated.

## What it does

- Installs the JDK into `/opt/java/<release>` (e.g. `25.0.5.1+2`), owned by the agent user.
  `/opt/java/current` points to the active JDK and is `JAVA_HOME`.
- Links every JDK tool into `/usr/local/bin` through `/opt/java/current`, so they take precedence
  over a distribution JDK in `/usr/bin` (the `claude` workload ships OpenJDK 25).
- **Install hook:** `slu-java-install --sync-truststore` imports
  `/etc/ssl/certs/ca-certificates.crt` into each installed JDK's `cacerts` with
  [`SyncTrustStore.java`](files/usr/local/lib/slu-sbx-java-kit/SyncTrustStore.java). Temurin
  doesn't read the system trust store, and without this step HTTPS through the sandbox proxy
  fails with `PKIX path building failed`. JDKs installed later with the helper are synced
  automatically.
- **Runtime network access:** Maven Central (`repo.maven.apache.org`, `repo1.maven.org`), Gradle
  (`services.gradle.org`, `downloads.gradle.org`, `plugins.gradle.org`,
  `plugins-artifacts.gradle.org`), and the Adoptium releases on GitHub for the helper
  (`GET`/`HEAD` on `github.com/adoptium/**` and GitHub's release-asset hosts).
- **Agent instructions:** [`slu-sbx-java-kit-context.md`](slu-sbx-java-kit-context.md) explains
  the setup and the helper, and asks the agent to switch JDKs only when asked or clearly needed.

No build tool is installed. Projects are expected to use their Maven or Gradle wrapper.
