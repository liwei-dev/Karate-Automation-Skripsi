package examples.user;

import com.intuit.karate.junit5.Karate;
import org.junit.jupiter.api.AfterAll;
import util.KarateReportUtils;

public class UserApiTest {

    @Karate.Test
    Karate runRegistration() {
        return Karate.run("registration").tags("@smoke").relativeTo(getClass());
    }

    @Karate.Test
    Karate runReset() {
        return Karate.run("reset").tags("@smoke").relativeTo(getClass());
    }

    @AfterAll
    static void mirrorReport() {
        KarateReportUtils.mirrorKarateReportToSurefire();
    }
}
