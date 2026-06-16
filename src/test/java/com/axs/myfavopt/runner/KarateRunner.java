package com.axs.myfavopt.runner;

import com.intuit.karate.Results;
import com.intuit.karate.Runner;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * KarateRunner — Single-threaded JUnit5 runner.
 *
 * Used for local development and debugging. Runs all features serially.
 * Provides Cucumber JSON output for Allure reporting.
 *
 * Usage:
 *   mvn test                              (default SIT)
 *   mvn test -Puat                        (UAT environment)
 *   mvn test -Plocal                      (local development)
 *   mvn test -Dkarate.tags=@smoke         (filter by tag)
 */
class KarateRunner {

    @Test
    void testAll() {
        Results results = Runner.path("classpath:features")
                .outputCucumberJson(true)
                .parallel(1);
        assertTrue(results.getFailCount() == 0, results.getErrorMessages());
    }
}