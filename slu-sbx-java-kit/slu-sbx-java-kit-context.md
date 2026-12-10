# Java (slu-sbx-java-kit)

This sandbox has an Eclipse Temurin JDK installed by the `slu-sbx-java-kit` mixin.

- `JAVA_HOME` is `/opt/java/current`, a symlink to the active JDK under `/opt/java/<release>`.
  `java`, `javac`, `jar`, `jshell`, `keytool` and the other JDK tools in `/usr/local/bin` point
  there, so they take precedence over any distribution JDK in `/usr/bin`.
- Check the active release with `java -version`.
- No build tool is installed. Use the project's wrapper (`./mvnw`, `./gradlew`). The sandbox
  allows Maven Central and the Gradle distribution/plugin portals.

## Changing the Java version

Use `slu-java-install` (no root needed). Run `slu-java-install --help` for details.

- `slu-java-install 21` installs the latest Java 21 release and makes it active.
  `slu-java-install 21.0.5+11` installs an exact Temurin release.
- `slu-java-install --list` shows installed JDKs. `slu-java-install --use <release>` switches
  between them without downloading.
- After switching, restart long-running JVMs such as Gradle daemons (`./gradlew --stop`).

Rules:

- Only change the active JDK when the user asks for it, or when the project clearly requires a
  different release (e.g. a toolchain or `maven.compiler.release` the active JDK cannot
  satisfy). In that case, say which version you switched to and why.
- Don't switch JDKs to work around unrelated build errors.
- Tell the user that the change is temporary: recreating the sandbox restores the JDK that the
  kit ships. For a permanent change, they should use a different kit tag or `java_version`.
- If HTTPS downloads fail with `PKIX path building failed`, run
  `slu-java-install --sync-truststore` to import the sandbox's CA certificates into every
  installed JDK.
