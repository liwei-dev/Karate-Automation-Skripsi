package util;

import java.io.IOException;
import java.nio.file.*;
import java.util.Comparator;

/**
 * Test utility to mirror Karate HTML reports into surefire-reports so the
 * pretty report is easy to find alongside JUnit XML.
 */
public final class KarateReportUtils {

    private KarateReportUtils() {}

    public static void mirrorKarateReportToSurefire() {
        Path targetDir = Paths.get("target");
        Path source = targetDir.resolve("karate-reports");
        Path destRoot = targetDir.resolve("surefire-reports").resolve("karate-html");

        try {
            if (!Files.exists(source)) {
                // nothing to mirror (e.g., only non-karate tests ran)
                return;
            }

            // Clean destination if exists
            if (Files.exists(destRoot)) {
                try {
                    Files.walk(destRoot)
                            .sorted(Comparator.reverseOrder())
                            .forEach(p -> {
                                try { Files.delete(p); } catch (IOException ignored) {}
                            });
                } catch (IOException ignored) {
                    // best-effort clean
                }
            }

            Files.createDirectories(destRoot);

            // Copy recursively
            Files.walk(source).forEach(path -> {
                Path relative = source.relativize(path);
                Path target = destRoot.resolve(relative);
                try {
                    if (Files.isDirectory(path)) {
                        if (!Files.exists(target)) {
                            Files.createDirectories(target);
                        }
                    } else {
                        Files.copy(path, target, StandardCopyOption.REPLACE_EXISTING);
                    }
                } catch (IOException ignored) {
                    // best-effort copy; ignore individual file errors
                }
            });
        } catch (Exception ignored) {
            // Don't fail the build because of report copying
        }
    }
}
