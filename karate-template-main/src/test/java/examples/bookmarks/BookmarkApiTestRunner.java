package examples.bookmarks;

import com.intuit.karate.junit5.Karate;
import org.junit.jupiter.api.AfterAll;
import util.KarateReportUtils;

public class BookmarkApiTestRunner {

    @Karate.Test
    Karate runBookmarkApi() {
        return Karate.run("bookmark-api").relativeTo(getClass());
    }

    @AfterAll
    static void mirrorReport() {
        KarateReportUtils.mirrorKarateReportToSurefire();
    }
}
