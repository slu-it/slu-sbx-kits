#!/usr/bin/env bash
# Smoke test for slu-sbx-java-kit. Runs as the agent user in the kit overlaid
# on a workload image (see .github/scripts/smoke-test.sh); the kit args the
# image was built with are exported as environment variables.
set -euo pipefail
: "${java_version:?}"

expect_java() {
  java -version 2>&1 | grep -Eq "version \"$1[.\"]" \
    || { java -version; echo "expected Java $1" >&2; exit 1; }
}

echo "--- JDK shipped by the kit"
java -version
expect_java "$java_version"
javac -version
test "$JAVA_HOME" = /opt/java/current
test "$(readlink -f "$(command -v java)")" = "$(readlink -f /opt/java/current/bin/java)"

echo "--- trust store import (install hook) is idempotent"
slu-java-install --sync-truststore
slu-java-install --sync-truststore | grep -q 'added 0 '

echo "--- switch to another release and back"
other="$([ "$java_version" = 21 ] && echo 25 || echo 21)"
slu-java-install "$other"
expect_java "$other"
javac -version 2>&1 | grep -q "javac $other"
slu-java-install --list
slu-java-install --use "$java_version"
expect_java "$java_version"
slu-java-install --remove "$other"
test "$(slu-java-install --list | wc -l)" -eq 1
