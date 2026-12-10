import java.io.ByteArrayInputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.security.KeyStore;
import java.security.MessageDigest;
import java.security.cert.Certificate;
import java.security.cert.CertificateFactory;
import java.util.Base64;
import java.util.Collections;
import java.util.HashSet;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Imports every certificate of a PEM bundle into the JDK trust store (cacerts)
 * that is not already present. Idempotent; runs in a single JVM.
 *
 * <p>Usage: {@code java SyncTrustStore.java <pem-bundle> [<keystore>]}. The
 * keystore defaults to {@code $JAVA_HOME/lib/security/cacerts}.
 *
 * <p>Requires Java 11 or later (single-file source launch).
 *
 * <p>The sandbox runs this as a lifecycle install hook so the JDK trusts the
 * sandbox proxy CA, which lives in the system bundle.
 */
public class SyncTrustStore {

    private static final char[] STORE_PASSWORD = "changeit".toCharArray();
    private static final Pattern PEM = Pattern.compile(
            "-----BEGIN CERTIFICATE-----(.+?)-----END CERTIFICATE-----", Pattern.DOTALL);

    public static void main(String[] args) throws Exception {
        if (args.length < 1 || args.length > 2) {
            System.err.println("usage: java SyncTrustStore.java <pem-bundle> [<keystore>]");
            System.exit(2);
        }
        Path bundle = Path.of(args[0]);
        Path store = args.length == 2
                ? Path.of(args[1])
                : Path.of(System.getProperty("java.home"), "lib", "security", "cacerts");

        if (!Files.isReadable(bundle)) {
            System.out.println("SyncTrustStore: bundle " + bundle + " not readable, nothing to do");
            return;
        }

        KeyStore keyStore = KeyStore.getInstance(store.toFile(), STORE_PASSWORD);
        Set<Certificate> known = new HashSet<>();
        for (String alias : Collections.list(keyStore.aliases())) {
            Certificate existing = keyStore.getCertificate(alias);
            if (existing != null) {
                known.add(existing);
            }
        }

        CertificateFactory factory = CertificateFactory.getInstance("X.509");
        String pem = Files.readString(bundle, StandardCharsets.US_ASCII);
        Matcher matcher = PEM.matcher(pem);
        int total = 0;
        int added = 0;
        while (matcher.find()) {
            total++;
            byte[] der = Base64.getMimeDecoder().decode(matcher.group(1));
            Certificate certificate = factory.generateCertificate(new ByteArrayInputStream(der));
            if (known.add(certificate)) {
                keyStore.setCertificateEntry(alias(der), certificate);
                added++;
            }
        }

        if (added > 0) {
            Path temp = Files.createTempFile(store.getParent(), "cacerts", ".tmp");
            try (OutputStream out = Files.newOutputStream(temp)) {
                keyStore.store(out, STORE_PASSWORD);
            }
            Files.move(temp, store, StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE);
            store.toFile().setReadable(true, false);
        }
        System.out.println("SyncTrustStore: added " + added + " of " + total
                + " certificates from " + bundle + " to " + store);
    }

    private static String alias(byte[] der) throws Exception {
        byte[] digest = MessageDigest.getInstance("SHA-256").digest(der);
        StringBuilder alias = new StringBuilder("sbx-");
        for (int i = 0; i < 12; i++) {
            alias.append(String.format("%02x", digest[i]));
        }
        return alias.toString();
    }
}
