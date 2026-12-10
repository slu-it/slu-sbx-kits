# Java (slu-sbx-java-kit)

This sandbox has an Eclipse Temurin JDK installed by the `slu-sbx-java-kit` mixin.

- `JAVA_HOME` is `/opt/java/openjdk`. `java`, `javac`, `jar`, `jshell`, `keytool` and the other
  JDK tools are linked into `/usr/local/bin`, so they take precedence over any distribution JDK
  in `/usr/bin`.
- Check the installed release with `java -version`.
- No build tool is installed. Use the project's wrapper (`./mvnw`, `./gradlew`). The sandbox
  allows Maven Central and the Gradle distribution/plugin portals.
- The sandbox's CA certificates are imported into the JDK trust store when the sandbox is
  created. If HTTPS downloads still fail with PKIX errors, re-run as root:
  `java /usr/local/lib/slu-sbx-java-kit/SyncTrustStore.java /etc/ssl/certs/ca-certificates.crt`.
