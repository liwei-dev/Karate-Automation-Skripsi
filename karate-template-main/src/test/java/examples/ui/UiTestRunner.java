package examples.ui;

import com.intuit.karate.junit5.Karate;
import org.junit.jupiter.api.AfterAll;
import util.KarateReportUtils;

public class UiTestRunner {

    @Karate.Test
    Karate testSearchUi() {
        return Karate.run("search-ui").relativeTo(getClass());
    }

    @Karate.Test
    Karate testAdminUi() {
        return Karate.run("admin-ui").relativeTo(getClass());
    }

    @AfterAll
    static void mirrorReport() {
        KarateReportUtils.mirrorKarateReportToSurefire();
    }
}
