package examples.loginwei;

import com.intuit.karate.junit5.Karate;
import org.junit.jupiter.api.AfterAll;
import util.KarateReportUtils;

public class LoginApiTestRunner {

    @Karate.Test
    Karate runLogin() {
        return Karate.run("login").relativeTo(getClass());
    }

    @AfterAll
    static void mirrorReport() {
        KarateReportUtils.mirrorKarateReportToSurefire();
    }
}
