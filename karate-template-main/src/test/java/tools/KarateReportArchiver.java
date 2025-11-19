package tools;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.nio.file.attribute.BasicFileAttributes;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class KarateReportArchiver {

    public static void main(String[] args) {
        try {
            new KarateReportArchiver().run();
        } catch (Exception e) {
            // Print a concise message but don't fail the build if reports are missing
            System.err.println("[KarateReportArchiver] WARNING: " + e.getMessage());
        }
    }

    private void run() throws IOException {
        Path projectRoot = Paths.get(System.getProperty("user.dir"));
        Path sourceDir = projectRoot.resolve("target").resolve("karate-reports");
        if (!Files.exists(sourceDir)) {
            throw new IOException("Karate report directory not found: " + sourceDir);
        }

        // Timestamped run folder under a persistent location outside target
        String ts = new SimpleDateFormat("yyyy-MM-dd_HH-mm-ss").format(new Date());
        Path historyRoot = projectRoot.resolve("reports").resolve("karate-history");
        Path destDir = historyRoot.resolve("run-" + ts);

        Files.createDirectories(destDir);
        copyRecursive(sourceDir, destDir);

        // Also capture Surefire XML for this run to enrich the index with commands and skip reasons
        Path surefireSrc = projectRoot.resolve("target").resolve("surefire-reports");
        if (Files.exists(surefireSrc)) {
            copySurefireXmls(surefireSrc, destDir.resolve("surefire-xml"));
        }

        // Extract summary numbers from the copied karate-summary-json.txt (best-effort)
        Path summaryJson = destDir.resolve("karate-summary-json.txt");
        Summary summary = parseSummary(summaryJson, ts);
        // Try to refine summary by aggregating per-feature JSONs when available
        try {
            Summary agg = aggregateFromFeatureJsons(destDir, summary.dateTime);
            if (agg != null) {
                summary = agg;
            }
        } catch (Exception e) {
            System.err.println("[KarateReportArchiver] Could not aggregate per-feature stats: " + e.getMessage());
        }

        // Ensure shared assets (css/js/images) exist at history root so the index can use Karate styling
        copyReportAssets(destDir, historyRoot);

        // Rebuild the index from all run-* folders so it always reflects current files
        String indexHtml = buildKarateStyledIndex(historyRoot);
        Path index = historyRoot.resolve("index.html");
        Files.createDirectories(historyRoot);
        Files.writeString(index, indexHtml, StandardCharsets.UTF_8, StandardOpenOption.CREATE, StandardOpenOption.TRUNCATE_EXISTING);

    // Provide a convenience PowerShell script to clear run history (Windows-friendly)
    writeClearScript(historyRoot);

        System.out.println("[KarateReportArchiver] Archived Karate report to " + destDir);
        System.out.println("[KarateReportArchiver] Updated history index at " + index);
    }

    private static void copyRecursive(Path source, Path dest) throws IOException {
        Files.walkFileTree(source, new SimpleFileVisitor<>() {
            @Override
            public FileVisitResult preVisitDirectory(Path dir, BasicFileAttributes attrs) throws IOException {
                Path targetDir = dest.resolve(source.relativize(dir).toString());
                if (!Files.exists(targetDir)) {
                    Files.createDirectories(targetDir);
                }
                return FileVisitResult.CONTINUE;
            }

            @Override
            public FileVisitResult visitFile(Path file, BasicFileAttributes attrs) throws IOException {
                Path targetFile = dest.resolve(source.relativize(file).toString());
                Files.copy(file, targetFile, StandardCopyOption.REPLACE_EXISTING);
                return FileVisitResult.CONTINUE;
            }
        });
    }

    private record Summary(String dateTime, int featuresPassed, int featuresFailed, int featuresSkipped,
                           int scenariosPassed, int scenariosFailed, double elapsedTimeSeconds, String link) {}

    private record SuiteRow(String className, int tests, int failures, int skipped, double timeSeconds) {}
    private record SkippedCase(String className, String testName, String message) {}

    private Summary parseSummary(Path summaryJson, String fallbackDate) {
        String json;
        try {
            json = Files.readString(summaryJson, StandardCharsets.UTF_8);
        } catch (IOException e) {
            // If not present, create a minimal summary
            return new Summary(fallbackDate, -1, -1, -1, -1, -1, -1, "karate-summary.html");
        }

        String date = extract(json, "\\\"resultDate\\\":\\\"([^\\\"]+)\\\"", fallbackDate);
        int featuresPassed = parseInt(extract(json, "\\\"featuresPassed\\\":(\\d+)", "0"));
        int featuresFailed = parseInt(extract(json, "\\\"featuresFailed\\\":(\\d+)", "0"));
        int featuresSkipped = parseInt(extract(json, "\\\"featuresSkipped\\\":(\\d+)", "0"));
        int scenariosPassed = parseInt(extract(json, "\\\"scenariosPassed\\\":(\\d+)", "0"));
        int scenariosFailed = parseInt(extract(json, "\\\"scenariosFailed\\\":(\\d+)", "0"));
        double elapsedMs = parseDouble(extract(json, "\\\"elapsedTime\\\":([0-9]+(?:\\.[0-9]+)?)", "0"));
        double elapsedSeconds = elapsedMs / 1000.0;
        return new Summary(date, featuresPassed, featuresFailed, featuresSkipped, scenariosPassed, scenariosFailed,
                elapsedSeconds, "karate-summary.html");
    }

    private static String extract(String text, String regex, String def) {
        Matcher m = Pattern.compile(regex).matcher(text);
        return m.find() ? m.group(1) : def;
    }

    private static int parseInt(String s) {
        try { return Integer.parseInt(s); } catch (Exception e) { return -1; }
    }

    private static double parseDouble(String s) {
        try { return Double.parseDouble(s); } catch (Exception e) { return -1; }
    }

    private static String buildRow(Summary s, String runFolder) {
        boolean failed = s.featuresFailed > 0 || s.scenariosFailed > 0;
        String rowClass = failed ? "failed" : "passed";
        long ts = parseTsFromRunFolder(runFolder);
        return String.format(
        "<tr class=\"%s\" data-ts=\"%d\">" +
        "<td><a href=\"%s/karate-summary.html\" target=\"_blank\">%s</a></td>" +
        "<td class=\"num\">%d</td><td class=\"num\">%d</td>" +
        "<td class=\"num\">%d</td><td class=\"num\">%d</td>" +
        "<td class=\"num\">%.0f</td>" +
        "</tr>",
        rowClass, ts, runFolder, escape(s.dateTime),
        s.featuresPassed, s.featuresFailed,
        s.scenariosPassed, s.scenariosFailed,
        s.elapsedTimeSeconds * 1000.0
    );
    }

    private static long parseTsFromRunFolder(String runFolder) {
        try {
            // expected format: run-YYYY-MM-DD_HH-mm-ss
            String part = runFolder.startsWith("run-") ? runFolder.substring(4) : runFolder;
            java.text.SimpleDateFormat f = new java.text.SimpleDateFormat("yyyy-MM-dd_HH-mm-ss");
            f.setLenient(false);
            return f.parse(part).getTime();
        } catch (Exception e) {
            return 0L;
        }
    }

    private static String escape(String s) {
        return s == null ? "" : s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;");
    }

    private String buildKarateStyledIndex(Path historyRoot) throws IOException {
        // Ensure history directory exists
        try {
            Files.createDirectories(historyRoot);
        } catch (IOException ignored) {}

        // Discover all run-* folders
        java.util.List<String> runs = new java.util.ArrayList<>();
        try (DirectoryStream<Path> stream = Files.newDirectoryStream(historyRoot, "run-*")) {
            for (Path p : stream) {
                if (Files.isDirectory(p)) {
                    runs.add(p.getFileName().toString());
                }
            }
        }
        runs.sort(java.util.Comparator.reverseOrder()); // newest first

        int runPass = 0;
        int runFail = 0;
        StringBuilder rows = new StringBuilder();
        String latestDate = "";
        String latestRunFolder = null;

        for (String folder : runs) {
            Path dir = historyRoot.resolve(folder);
            Path summaryJson = dir.resolve("karate-summary-json.txt");
            Summary s = parseSummary(summaryJson, folder);
            try {
                Summary agg = aggregateFromFeatureJsons(dir, s.dateTime);
                if (agg != null) {
                    s = agg;
                }
            } catch (Exception e) {
                // ignore aggregation issues for history rendering
            }

            boolean isFailed = (s.featuresFailed > 0 || s.scenariosFailed > 0);
            if (isFailed) runFail++; else runPass++;
            if (latestDate.isEmpty()) { latestDate = s.dateTime; latestRunFolder = folder; }
            rows.append(buildRow(s, folder)).append('\n');
        }

        // Build latest-run enriched details (commands + skip reasons) if we have Surefire XML
        String latestDetailsHtml = "";
        if (latestRunFolder != null) {
            Path latestSurefire = historyRoot.resolve(latestRunFolder).resolve("surefire-xml");
            if (Files.exists(latestSurefire)) {
                var suites = new java.util.ArrayList<SuiteRow>();
                var skipped = new java.util.ArrayList<SkippedCase>();
                parseSurefireDir(latestSurefire, suites, skipped);
                latestDetailsHtml = buildLatestDetailsHtml(suites, skipped);
            }
        }

        return karateIndexHtml(runPass, runFail, latestDate, rows.toString(), latestDetailsHtml);
    }

    private static String karateIndexHtml(int passed, int failed, String date, String rowsHtml, String latestDetailsHtml) {
        return "<!DOCTYPE html>\n" +
                "<html lang=\"en\">\n<head>\n" +
                "  <meta charset=\"utf-8\"/>\n" +
                "  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1, shrink-to-fit=no\"/>\n" +
                "  <link rel=\"stylesheet\" href=\"res/bootstrap.min.css\" type=\"text/css\"/>\n" +
                "  <link rel=\"stylesheet\" href=\"res/karate-report.css\" type=\"text/css\"/>\n" +
                "  <link rel=\"shortcut icon\" href=\"favicon.ico\"/>\n" +
                "  <title>Karate History</title>\n" +
                "</head>\n<body>\n" +
                "  <div id=\"root-container\">\n" +
                "    <div id=\"leftnav\">\n" +
                "      <div>\n" +
                "        <div class=\"nav-logo\">\n" +
                "          <a href=\"https://karatelabs.io\"><img src=\"karate-labs-logo-ring.svg\" alt=\"Karate Labs\"/></a>\n" +
                "          <div class=\"nav-count\">\n" +
                "            <div id=\"nav-pass\" class=\"bg-success\">" + passed + "</div>\n" +
                "            <div id=\"nav-fail\" class=\"bg-danger\">" + failed + "</div>\n" +
                "          </div>\n" +
                "        </div>\n" +
                "        <div id=\"nav-env\"><div></div></div>\n" +
                "        <div id=\"nav-type\"><div>Runs</div></div>\n" +
                "        <div id=\"nav-date\"><div>" + escape(date) + "</div></div>\n" +
                "      </div>\n" +
                "    </div>\n" +
                "    <div id=\"content\">\n" +
                "      <div class=\"page-heading alert alert-primary\">History\n" +
                "        <div class=\"float-right\">\n" +
                "          <button class=\"btn btn-sm btn-danger mr-2\" onclick=\"clearHistoryView()\">Clear</button>\n" +
                "          <button class=\"btn btn-sm btn-outline-secondary\" onclick=\"resetHistoryView()\">Show All</button>\n" +
                "        </div>\n" +
                "      </div>\n" +
                "      " + (latestDetailsHtml == null ? "" : latestDetailsHtml) + "\n" +
                "      <div id=\"filter-info\" class=\"alert alert-info py-1 px-2 d-none\"></div>\n" +
                "      <table class=\"features-table table table-sm\">\n" +
                "        <thead>\n<tr>\n" +
                "          <th>Run</th>\n" +
                "          <th class=\"num\">Features Passed</th>\n" +
                "          <th class=\"num\">Features Failed</th>\n" +
                "          <th class=\"num\">Scenarios Passed</th>\n" +
                "          <th class=\"num\">Scenarios Failed</th>\n" +
                "          <th class=\"num\">Time (ms)</th>\n" +
                "        </tr></thead>\n" +
                "        <tbody>\n" + rowsHtml +
                "        </tbody>\n" +
                "      </table>\n" +
                "    </div>\n" +
                "  </div>\n" +
                "  <script type=\"text/javascript\" src=\"res/jquery.min.js\"></script>\n" +
                "  <script type=\"text/javascript\" src=\"res/jquery.tablesorter.min.js\"></script>\n" +
                "  <script type=\"text/javascript\" src=\"res/bootstrap.min.js\"></script>\n" +
                "  <script type=\"text/javascript\" src=\"res/karate-report.js\"></script>\n" +
                "  <script>\n" +
                "    function copyCmd(cmd){ if(navigator.clipboard){ navigator.clipboard.writeText(cmd); } }\n" +
                "    function applyFilter(){\n" +
                "      var cutoff = localStorage.getItem('karateHistoryClearAfter');\n" +
                "      var rows = document.querySelectorAll('tbody tr');\n" +
                "      var pass=0, fail=0;\n" +
                "      var anyHidden=false;\n" +
                "      rows.forEach(function(r){\n" +
                "        var ts = parseInt(r.getAttribute('data-ts')||'0');\n" +
                "        var show = !cutoff || (ts > parseInt(cutoff));\n" +
                "        r.style.display = show ? '' : 'none';\n" +
                "        if(show){ if(r.classList.contains('failed')) fail++; else pass++; } else { anyHidden=true; }\n" +
                "      });\n" +
                "      document.getElementById('nav-pass').innerText = pass;\n" +
                "      document.getElementById('nav-fail').innerText = fail;\n" +
                "      var info = document.getElementById('filter-info');\n" +
                "      if(anyHidden){\n" +
                "        var d = new Date(parseInt(cutoff));\n" +
                "        info.textContent = 'View cleared up to: ' + d.toLocaleString();\n" +
                "        info.classList.remove('d-none');\n" +
                "      } else { info.classList.add('d-none'); }\n" +
                "    }\n" +
                "    function clearHistoryView(){\n" +
                "      localStorage.setItem('karateHistoryClearAfter', Date.now().toString());\n" +
                "      applyFilter();\n" +
                "    }\n" +
                "    function resetHistoryView(){\n" +
                "      localStorage.removeItem('karateHistoryClearAfter');\n" +
                "      applyFilter();\n" +
                "    }\n" +
                "    window.addEventListener('load', applyFilter);\n" +
                "  </script>\n" +
                "</body>\n</html>\n";
    }

    

    private static void copyReportAssets(Path fromRunDir, Path historyRoot) throws IOException {
        Path fromRes = fromRunDir.resolve("res");
        Path toRes = historyRoot.resolve("res");
        if (Files.exists(fromRes)) {
            copyRecursive(fromRes, toRes);
        }
        // Copy common images and favicon to history root if present
        copyIfExists(fromRunDir.resolve("favicon.ico"), historyRoot.resolve("favicon.ico"));
        copyIfExists(fromRunDir.resolve("karate-labs-logo-ring.svg"), historyRoot.resolve("karate-labs-logo-ring.svg"));
        copyIfExists(fromRunDir.resolve("karate-logo.svg"), historyRoot.resolve("karate-logo.svg"));
        copyIfExists(fromRunDir.resolve("karate-logo.png"), historyRoot.resolve("karate-logo.png"));
    }

    private static void copyIfExists(Path src, Path dest) throws IOException {
        if (Files.exists(src)) {
            Files.createDirectories(dest.getParent());
            Files.copy(src, dest, StandardCopyOption.REPLACE_EXISTING);
        }
    }

    private static void writeClearScript(Path historyRoot) throws IOException {
        String ps = "# Clear Karate report history\r\n" +
                "$here = Split-Path -Parent $MyInvocation.MyCommand.Path\r\n" +
                "$runs = Get-ChildItem -Path $here -Directory -Filter 'run-*' -ErrorAction SilentlyContinue\r\n" +
                "foreach($d in $runs){ Remove-Item -Recurse -Force -LiteralPath $d.FullName -ErrorAction SilentlyContinue }\r\n" +
                "Write-Host \"History cleared. Re-run 'mvn verify' to regenerate index.\"\r\n";
        Path ps1 = historyRoot.resolve("clear-history.ps1");
        Files.writeString(ps1, ps, StandardCharsets.UTF_8, StandardOpenOption.CREATE, StandardOpenOption.TRUNCATE_EXISTING);
    }

    private Summary aggregateFromFeatureJsons(Path destDir, String date) throws IOException {
        int featuresPassed = 0;
        int featuresFailed = 0;
        int featuresSkipped = 0; // not available from file set
        int scenariosPassed = 0;
        int scenariosFailed = 0;
        double totalMillis = 0.0;

        try (DirectoryStream<Path> stream = Files.newDirectoryStream(destDir, "*.karate-json.txt")) {
            boolean any = false;
            for (Path p : stream) {
                any = true;
                String json = Files.readString(p, StandardCharsets.UTF_8);
                int fFailed = parseInt(extract(json, "\\\"failedCount\\\":(\\d+)", "0"));
                int pCount = parseInt(extract(json, "\\\"passedCount\\\":(\\d+)", "0"));
                double dur = parseDouble(extract(json, "\\\"durationMillis\\\":([0-9]+(?:\\.[0-9]+)?)", "0"));
                scenariosPassed += pCount;
                scenariosFailed += fFailed;
                if (fFailed > 0) featuresFailed++; else featuresPassed++;
                totalMillis += dur;
            }
            if (any) {
                return new Summary(date, featuresPassed, featuresFailed, featuresSkipped,
                        scenariosPassed, scenariosFailed, totalMillis / 1000.0, "karate-summary.html");
            }
        }
        return null;
    }

    private static void copySurefireXmls(Path from, Path to) throws IOException {
        Files.createDirectories(to);
        try (DirectoryStream<Path> stream = Files.newDirectoryStream(from, "TEST-*.xml")) {
            for (Path p : stream) {
                Files.copy(p, to.resolve(p.getFileName().toString()), StandardCopyOption.REPLACE_EXISTING);
            }
        }
    }

    private static void parseSurefireDir(Path surefireDir, java.util.List<SuiteRow> suitesOut, java.util.List<SkippedCase> skippedOut) throws IOException {
        try (DirectoryStream<Path> stream = Files.newDirectoryStream(surefireDir, "TEST-*.xml")) {
            for (Path p : stream) {
                String xml = Files.readString(p, StandardCharsets.UTF_8);
                // suite attributes
                String name = extract(xml, "name=\"([^\"]+)\"", p.getFileName().toString());
                int tests = parseInt(extract(xml, "tests=\"(\\d+)\"", "0"));
                int failures = parseInt(extract(xml, "failures=\"(\\d+)\"", "0"));
                int skipped = parseInt(extract(xml, "skipped=\"(\\d+)\"", "0"));
                double time = parseDouble(extract(xml, "time=\"([0-9]+(?:\\.[0-9]+)?)\"", "0"));
                suitesOut.add(new SuiteRow(name, tests, failures, skipped, time));

                // skipped testcases
                // naive scan: <testcase name="..." classname="..."> ... <skipped message="..."/> ... </testcase>
                java.util.regex.Pattern tc = java.util.regex.Pattern.compile(
                        "<testcase\\s+[^>]*name=\\\"([^\\\"]+)\\\"[^>]*classname=\\\"([^\\\"]+)\\\"[^>]*>(.*?)</testcase>",
                        java.util.regex.Pattern.DOTALL);
                java.util.regex.Matcher m = tc.matcher(xml);
                while (m.find()) {
                    String tname = m.group(1);
                    String cname = m.group(2);
                    String body = m.group(3);
                    if (body.contains("<skipped")) {
                        String msg = extract(body, "<skipped[^>]*message=\\\"([^\\\"]*)\\\"", "");
                        skippedOut.add(new SkippedCase(cname, tname, msg));
                    }
                }
            }
        }
        // sort for stable display
        suitesOut.sort(java.util.Comparator.comparing(SuiteRow::className));
        skippedOut.sort(java.util.Comparator.comparing(SkippedCase::className).thenComparing(SkippedCase::testName));
    }

    private static String buildLatestDetailsHtml(java.util.List<SuiteRow> suites, java.util.List<SkippedCase> skipped) {
        StringBuilder sb = new StringBuilder();
        // Commands table
        sb.append("<div class=\"card mb-3\">");
        sb.append("<div class=\"card-header\">Latest run: re-run commands</div>");
        sb.append("<div class=\"card-body p-2\">");
                sb.append("<table class=\"table table-sm table-striped mb-0\"><thead><tr>");
                sb.append("<th>Test Class</th><th class=\"num\">Tests</th><th class=\"num\">Fail</th><th class=\"num\">Skip</th><th>Command</th></tr></thead><tbody>");
        for (SuiteRow s : suites) {
            String cmd = "mvn -q -Dtest=" + s.className() + " test";
            sb.append("<tr><td>").append(escape(s.className())).append("</td>")
                            .append("<td class=\"num\">").append(s.tests()).append("</td>")
                            .append("<td class=\"num\">").append(s.failures()).append("</td>")
                            .append("<td class=\"num\">").append(s.skipped()).append("</td>")
              .append("<td><code>").append(escape(cmd)).append("</code> ")
                            .append("<button class=\"btn btn-sm btn-outline-primary\" onclick=\"copyCmd('")
              .append(cmd.replace("'", "\\'"))
                            .append("')\">Copy</button></td></tr>");
        }
        sb.append("</tbody></table></div></div>");

        // Skipped reasons
        if (!skipped.isEmpty()) {
            sb.append("<div class=\"card mb-3\">");
            sb.append("<div class=\"card-header\">Skipped tests and reasons</div>");
            sb.append("<div class=\"card-body p-2\">");
            sb.append("<table class=\"table table-sm table-bordered mb-0\"><thead><tr><th>Test</th><th>Reason</th></tr></thead><tbody>");
            for (SkippedCase sc : skipped) {
                String testId = sc.className() + "#" + sc.testName();
                sb.append("<tr><td>").append(escape(testId)).append("</td>")
                  .append("<td>").append(escape(sc.message())).append("</td></tr>");
            }
            sb.append("</tbody></table></div></div>");
        }
        return sb.toString();
    }
}
