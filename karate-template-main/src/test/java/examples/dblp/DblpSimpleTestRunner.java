package examples.dblp;

import com.intuit.karate.junit5.Karate;
import org.junit.jupiter.api.Disabled;
import org.junit.jupiter.api.AfterAll;
import util.KarateReportUtils;

/**
 * Simple DBLP API Test Runner for LiweiScholar
 */
@Disabled("Flaky external DBLP API; enable and run on-demand")
class DblpSimpleTestRunner {

    @Karate.Test
    Karate testDblpSimplePublication() {
        return Karate.run("dblp-publication-simple").relativeTo(getClass());
    }

    @AfterAll
    static void mirrorReport() {
        KarateReportUtils.mirrorKarateReportToSurefire();
    }
}