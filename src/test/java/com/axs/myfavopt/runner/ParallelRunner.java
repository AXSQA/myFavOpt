package com.axs.myfavopt.runner;

import com.intuit.karate.Results;
import com.intuit.karate.Runner;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * ParallelRunner — Multi-threaded CI runner.
 *
 * Used for faster execution in CI/CD pipelines. Runs features across
 * multiple threads. Thread count controlled by -Dkarate.threads.
 *
 * Usage:
 *   mvn test -Pparallel
 *   mvn test -Pparallel -Dkarate.threads=10
 *   mvn test -Pparallel -Dkarate.tags=@smoke
 */
class ParallelRunner {

    @Test
    void testParallel() {
        String threads = System.getProperty("karate.threads", "5");
        Results results = Runner.path("classpath:features")
                .outputCucumberJson(true)
                .parallel(Integer.parseInt(threads));
        assertTrue(results.getFailCount() == 0, results.getErrorMessages());
    }
}