import java.io.FileWriter;
import java.io.PrintWriter;

public final class OrbisboidSmoke {
    public static void main(String[] args) {
        try (PrintWriter out = new PrintWriter(new FileWriter(
                "/data/orbisboid/logs/orbisboid-java-smoke.log", false))) {
            String[] lines = {
                "Hello from Java on PS4!",
                "Orbisboid Java smoke execution: SUCCESS",
                "java.version=" + System.getProperty("java.version"),
                "java.home=" + System.getProperty("java.home"),
                "os.name=" + System.getProperty("os.name"),
                "os.arch=" + System.getProperty("os.arch"),
                "user.dir=" + System.getProperty("user.dir")
            };
            for (String line : lines) { System.out.println(line); out.println(line); }
        } catch (Exception e) {
            e.printStackTrace();
            throw new RuntimeException(e);
        }
    }
}
