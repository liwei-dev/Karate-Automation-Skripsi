package examples.user;

import com.intuit.karate.junit5.Karate;
import org.junit.jupiter.api.AfterAll;
import util.KarateReportUtils;

public class UserApiTestRunner {

    @Karate.Test
    Karate runRegistration() {
        return Karate.run("registration").relativeTo(getClass());
    }

    @Karate.Test
    Karate runReset() {
        return Karate.run("reset").relativeTo(getClass());
    }

    @AfterAll
    static void mirrorReport() {
        KarateReportUtils.mirrorKarateReportToSurefire();
    }
}
