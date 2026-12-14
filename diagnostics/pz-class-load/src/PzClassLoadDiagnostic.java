import java.io.PrintWriter;
import java.io.StringWriter;
import java.lang.reflect.Method;
import java.lang.reflect.Modifier;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.time.Instant;

/**
 * Read-only Project Zomboid class-resolution probe. It never initializes or
 * invokes game classes and does not load native libraries intentionally.
 */
public final class PzClassLoadDiagnostic {
    private static final Path LOG = Path.of(
            "/data/orbisboid/logs/pz-class-load.log");
    private static PrintWriter log;

    private PzClassLoadDiagnostic() { }

    public static void main(String[] args) {
        try {
            Files.createDirectories(LOG.getParent());
            log = new PrintWriter(Files.newBufferedWriter(LOG,
                    StandardOpenOption.CREATE, StandardOpenOption.TRUNCATE_EXISTING,
                    StandardOpenOption.WRITE));
            report("START " + Instant.now());
            report("java.version=" + System.getProperty("java.version"));
            report("java.class.path=" + System.getProperty("java.class.path"));

            ClassLoader loader = Thread.currentThread().getContextClassLoader();
            String[] names = {
                    "zombie.gameStates.MainScreenState",
                    "zombie.network.GameServer",
                    "org.lwjgl.Version"
            };
            for (String name : names) inspect(name, loader);

            report("COMPLETE");
            log.flush();
        } catch (Throwable t) {
            report("DIAGNOSTIC_FATAL " + describe(t));
        } finally {
            if (log != null) {
                log.flush();
                log.close();
            }
        }
    }

    private static void inspect(String name, ClassLoader loader) {
        report("CLASS " + name);
        final Class<?> type;
        try {
            type = Class.forName(name, false, loader);
            report("  LOAD=SUCCESS initialized=false");
            report("  LOADER=" + type.getClassLoader());
            report("  MODIFIERS=" + Modifier.toString(type.getModifiers()));
        } catch (Throwable t) {
            report("  LOAD=FAILURE " + describe(t));
            return;
        }

        try {
            Method[] methods = type.getDeclaredMethods();
            report("  REFLECTION=SUCCESS declaredMethods=" + methods.length);
            for (Method method : methods) {
                report("    METHOD " + Modifier.toString(method.getModifiers()) + " "
                        + method.getReturnType().getTypeName() + " " + method.getName()
                        + " parameterCount=" + method.getParameterCount());
            }
        } catch (Throwable t) {
            report("  REFLECTION=FAILURE " + describe(t));
        }
    }

    private static String describe(Throwable t) {
        StringWriter text = new StringWriter();
        t.printStackTrace(new PrintWriter(text));
        Throwable root = t;
        while (root.getCause() != null && root.getCause() != root) {
            root = root.getCause();
        }
        return "exception=" + t.getClass().getName() + ": " + t.getMessage()
                + " root=" + root.getClass().getName() + ": " + root.getMessage()
                + "\n" + text;
    }

    private static void report(String text) {
        System.out.println(text);
        if (log != null) {
            log.println(text);
            log.flush();
        }
    }
}
