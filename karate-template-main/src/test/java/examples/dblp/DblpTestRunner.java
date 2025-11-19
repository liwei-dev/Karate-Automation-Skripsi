package examples.dblp;

import com.intuit.karate.junit5.Karate;
import org.junit.jupiter.api.Disabled;
import org.junit.jupiter.api.AfterAll;
import util.KarateReportUtils;

/**
 * DBLP API Integration Test Runner for LiweiScholar
 * Tests the external DBLP APIs used by LiweiScholar for academic search
 */
@Disabled("Flaky external DBLP API; enable and run on-demand")
class DblpTestRunner {

    @Karate.Test
    Karate testDblpPublicationApi() {
        return Karate.run("dblp-publication-api").relativeTo(getClass());
    }

    @Karate.Test  
    Karate testDblpAuthorApi() {
        return Karate.run("dblp-author-api").relativeTo(getClass());
    }

    @Karate.Test
    Karate testDblpVenueApi() {
        return Karate.run("dblp-venue-api").relativeTo(getClass());
    }

    @Karate.Test
    Karate testDblpIntegration() {
        return Karate.run("dblp-integration").relativeTo(getClass());
    }

    @Karate.Test
    Karate testAllDblpApis() {
        return Karate.run("classpath:examples/dblp").tags("@dblp");
    }

    @AfterAll
    static void mirrorReport() {
        KarateReportUtils.mirrorKarateReportToSurefire();
    }
}