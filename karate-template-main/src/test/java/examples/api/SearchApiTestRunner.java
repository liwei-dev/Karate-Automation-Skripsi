package examples.api;

import com.intuit.karate.junit5.Karate;
import org.junit.jupiter.api.AfterAll;
import util.KarateReportUtils;

public class SearchApiTestRunner {
    @Karate.Test
    Karate runSearch() {
        return Karate.run("liweischolar-dblp-search").relativeTo(getClass());
    }

    @AfterAll
    static void mirrorReport() {
        KarateReportUtils.mirrorKarateReportToSurefire();
    }
}
