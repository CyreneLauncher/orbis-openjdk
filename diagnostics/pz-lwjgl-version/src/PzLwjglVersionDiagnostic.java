import java.io.PrintWriter;
import java.io.StringWriter;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.time.Instant;

/** Initializes only org.lwjgl.Version and calls only its getVersion method. */
public final class PzLwjglVersionDiagnostic {
    private static final Path LOG = Path.of(
            "/data/orbisboid/logs/pz-lwjgl-version.log");

    private PzLwjglVersionDiagnostic() { }

    public static void main(String[] args) {
        StringBuilder report = new StringBuilder();
        Throwable diagnosticFailure = null;
        try {
            report.append("START ").append(Instant.now()).append('\n');
            report.append("java.version=").append(System.getProperty("java.version")).append('\n');
            report.append("java.class.path=").append(System.getProperty("java.class.path")).append('\n');
            report.append("INITIALIZING=org.lwjgl.Version\n");
            ClassLoader loader = Thread.currentThread().getContextClassLoader();
            Class<?> versionClass = Class.forName("org.lwjgl.Version", true, loader);
            report.append("INITIALIZATION=SUCCESS\n");
            report.append("CALL=org.lwjgl.Version.getVersion()\n");
            Object value = versionClass.getMethod("getVersion").invoke(null);
            report.append("LWJGL_VERSION=").append(value).append('\n');
            if (!(value instanceof String)) {
                throw new IllegalStateException("getVersion() did not return a String");
            }
        } catch (Throwable failure) {
            diagnosticFailure = failure;
            report.append("EXCEPTION_AND_STACK_TRACE:\n");
            StringWriter trace = new StringWriter();
            failure.printStackTrace(new PrintWriter(trace));
            report.append(trace);
        }

        boolean success = diagnosticFailure == null;
        report.append("FINAL_STATUS=").append(success ? "PASS" : "FAIL").append('\n');
        try {
            Files.createDirectories(LOG.getParent());
            Files.writeString(LOG, report.toString(), StandardCharsets.UTF_8,
                    StandardOpenOption.CREATE, StandardOpenOption.TRUNCATE_EXISTING,
                    StandardOpenOption.WRITE);
        } catch (Throwable logFailure) {
            System.err.println("FINAL_STATUS=FAIL");
            System.err.println("Diagnostic log write failed: " + logFailure);
            if (diagnosticFailure != null) {
                diagnosticFailure.printStackTrace(System.err);
            }
            logFailure.printStackTrace(System.err);
            throw new IllegalStateException("Diagnostic log write failed", logFailure);
        }
        if (!success) {
            throw new IllegalStateException("LWJGL Version diagnostic failed; details saved to " + LOG);
        }
    }
}
