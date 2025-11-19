package examples.suites;

import com.intuit.karate.Results;
import com.intuit.karate.Runner;
import static org.junit.jupiter.api.Assertions.*;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.parallel.Execution;
import org.junit.jupiter.api.parallel.ExecutionMode;
// Re-enabled aggregate suite runner now that individual feature stability is confirmed.
// NOTE: Keep this runner active; exclude flaky or very slow tags via tag expressions where needed.
public class ApiTestSuites {

    @Test
    @DisplayName("Authentication Test Suite")
    void testAuthentication() {
    Results results = Runner.path("classpath:examples/loginwei", "classpath:examples/user")
        .tags("@login", "@registration") // logical AND: scenarios having both tags; adjust if too restrictive
                .parallel(3);
        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }

    @Test
    @DisplayName("User Management Test Suite")
    void testUserManagement() {
        Results results = Runner.path("classpath:examples/user")
                .tags("@profile", "@registration")
                .parallel(2);
        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }

    @Test
    @DisplayName("Security Test Suite")
    void testSecurity() {
        Results results = Runner.path(
                        "classpath:examples/user",
                        "classpath:examples/loginwei",
                        "classpath:examples/bookmarks"
                )
        .tags("@security") // security-focused tags
                .parallel(1); // Run security tests sequentially
        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }

    @Test
    @DisplayName("Validation Test Suite")
    void testValidation() {
        Results results = Runner.path(
                        "classpath:examples/user",
                        "classpath:examples/loginwei",
                        "classpath:examples/bookmarks"
                )
        .tags("@validation") // input validation scenarios
                .parallel(3);
        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }

    @Test
    @DisplayName("Performance Test Suite")
    @Execution(ExecutionMode.SAME_THREAD)
    void testPerformance() {
        Results results = Runner.path(
                        "classpath:examples/user",
                        "classpath:examples/loginwei",
                        "classpath:examples/bookmarks"
                )
        .tags("@performance") // performance / timing scenarios
                .parallel(1); // Performance tests should run sequentially
        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }

    @Test
    @DisplayName("Positive Test Cases Only")
    void testPositiveCases() {
        Results results = Runner.path(
                        "classpath:examples/user",
                        "classpath:examples/loginwei",
                        "classpath:examples/bookmarks"
                )
        .tags("@positive") // positive-path assertions
                .parallel(5);
        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }

    @Test
    @DisplayName("Negative Test Cases Only")
    void testNegativeCases() {
        Results results = Runner.path(
                        "classpath:examples/user",
                        "classpath:examples/loginwei",
                        "classpath:examples/bookmarks"
                )
        .tags("@negative") // negative / error scenarios
                .parallel(3);
        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }

    @Test
    @DisplayName("Boundary Test Cases")
    void testBoundaryCases() {
        Results results = Runner.path(
                        "classpath:examples/user",
                        "classpath:examples/loginwei",
                        "classpath:examples/bookmarks"
                )
        .tags("@boundary") // boundary value scenarios
                .parallel(2);
        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }

    @Test
    @DisplayName("Full Regression Suite")
    void testFullRegression() {
        Results results = Runner.path(
                        "classpath:examples/user",
                        "classpath:examples/loginwei",
                        "classpath:examples/bookmarks"
                )
                .tags("~@performance") // Exclude performance from regression; only API features included
                .outputCucumberJson(true)
                .parallel(5);
        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }

    @Test
    @DisplayName("Smoke Test Suite")
    void testSmoke() {
        Results results = Runner.path(
                        "classpath:examples/user",
                        "classpath:examples/loginwei",
                        "classpath:examples/bookmarks"
                )
        .tags("@login", "@profile")
                .parallel(2);
        assertEquals(0, results.getFailCount(), results.getErrorMessages());
    }
}