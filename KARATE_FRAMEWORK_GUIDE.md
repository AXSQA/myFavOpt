# Karate API Test Framework — Project Scaffolding Guide

Use this guide to give to an AI (or a human) to create a complete Karate test automation framework for **any new API project**. This is a template based on the Recurring Engine test framework pattern.

---

## 1. Project Structure

```
new-project-api-tests/
├── pom.xml
├── README.md
├── .gitignore
├── resource/
│   ├── api-spec.yaml              # OpenAPI spec if available
│   ├── api-spec.json              # OpenAPI spec (exported from Apicurio/Swagger)
│   ├── postman_collection.json    # Postman collection for reference
│   └── test-cases.md              # Test case definitions in markdown
├── src/
│   └── test/
│       ├── java/
│       │   └── com/yourorg/yourproject/
│       │       ├── runner/
│       │       │   ├── KarateRunner.java          # Single-threaded JUnit5 runner
│       │       │   └── ParallelRunner.java        # Multi-threaded CI runner
│       │       └── util/
│       │           └── CustomHttpClientFactory.java  # Optional: proxy/http customizations
│       └── resources/
│           ├── karate-config.js               # Global config (env, base URL, test data)
│           ├── logback-test.xml               # Logging config (console + file appenders)
│           ├── allure.properties              # Allure reporting config
│           └── features/
│               ├── common/
│               │   └── helpers.js             # Shared utilities (uuid, dates, builders)
│               ├── suite01-login/
│               │   └── login.feature
│               ├── suite02-users/
│               │   └── users.feature
│               ├── suite03-payments/
│               │   └── payments.feature
│               └── ...
```

---

## 2. pom.xml — Dependencies

The Maven POM is the backbone. It needs Karate, JUnit 5, Allure for reporting, and Logback for logging.

### Key dependencies:

| Dependency | Version | Purpose |
|-----------|---------|---------|
| `karate-junit6` | 2.0.9 | Karate test engine + JUnit 6 integration |
| `junit-jupiter` | 5.11.4 | JUnit 5 test lifecycle |
| `allure-junit5` | 2.29.0 | Allure reporting integration |
| `logback-classic` | 1.5.12 | Logging framework |

### Build profiles:

| Profile | Purpose | Command |
|---------|---------|---------|
| `sit` (default) | SIT environment | `mvn test` |
| `uat` | UAT environment | `mvn test -Puat` |
| `local` | Local development | `mvn test -Plocal` |
| `parallel` | Multi-threaded CI | `mvn test -Pparallel` |

### Key POM configuration:

- **Java 21+** required (Karate 2.x uses virtual threads)
- **maven-surefire-plugin** — runs tests, passes `karate.env` system property
- **allure-maven** — generates Allure HTML reports
- Environment profiles override `karate.env` property automatically

**See attached `pom.xml` for the full template.**

---

## 3. Runners

### KarateRunner.java (Single-threaded)

Used for local development and debugging. Runs all features serially.

```java
package com.yourorg.yourproject.runner;

import com.intuit.karate.Results;
import com.intuit.karate.Runner;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.assertTrue;

class KarateRunner {

    @Test
    void testAll() {
        Results results = Runner.path("classpath:features")
                .outputCucumberJson(true)
                .parallel(1);
        assertTrue(results.getFailCount() == 0, results.getErrorMessages());
    }
}
```

### ParallelRunner.java (CI)

Used for faster execution in CI/CD pipelines. Runs features across multiple threads.

```java
package com.yourorg.yourproject.runner;

import com.intuit.karate.Results;
import com.intuit.karate.Runner;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.assertTrue;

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
```

---

## 4. karate-config.js — Global Configuration

This is the **most important file**. It's loaded before every feature file automatically. All properties returned become variables available in `.feature` files.

### Template:

```javascript
/**
 * karate-config.js — Global configuration for all Karate tests.
 *
 * Loaded automatically before every feature file.
 * All returned properties are available as variables in .feature files.
 *
 * Environment selection (default = sit):
 *   mvn test -Puat              → UAT environment
 *   mvn test -Plocal            → localhost:9050
 *   mvn test -Dkarate.env=sit   → explicit SIT
 *
 * Optional auth:
 *   mvn test -Dbearer.token=eyJhbG...
 */
function fn() {
  var env = karate.env;
  karate.log('====================================================');
  karate.log('  TEST FRAMEWORK INITIALISING');
  karate.log('  karate.env =', env || '(not set, defaulting to sit)');
  karate.log('====================================================');

  if (!env) {
    env = 'sit';
  }

  // ---------------------------------------------------------------------------
  // Date utilities (java.time API — available via GraalVM polyglot in Karate)
  // ---------------------------------------------------------------------------
  var LocalDate = Java.type('java.time.LocalDate');
  var DateTimeFormatter = Java.type('java.time.format.DateTimeFormatter');
  var today = LocalDate.now();
  var ISO = DateTimeFormatter.ISO_LOCAL_DATE;

  // ---------------------------------------------------------------------------
  // Base configuration (env-agnostic)
  // ---------------------------------------------------------------------------
  var config = {
    env: env,

    // --- Test data ---
    merchantId:  'your_merchant_id',      // <-- REPLACE with your test data
    billerId:    'your_biller_id',        // <-- REPLACE with your test data

    // --- Computed dates (ISO yyyy-MM-dd) ---
    todayDate:        today.format(ISO),
    futureStartDate:  today.plusDays(5).format(ISO),
    futureAnchorDate: today.plusDays(5).format(ISO),
    futureMidDate:    today.plusDays(30).format(ISO),
    futureEndDate:    today.plusDays(365).format(ISO),
    pastDate:         today.minusDays(1).format(ISO),

    // --- Timeouts ---
    connectTimeout: 30000,
    readTimeout:    60000
  };

  // ---------------------------------------------------------------------------
  // Environment-specific overrides
  // ---------------------------------------------------------------------------
  if (env === 'sit') {
    config.baseUrl = 'https://api.sit.yourcompany.com';  // <-- REPLACE
    karate.log('Environment: SIT →', config.baseUrl);

  } else if (env === 'uat') {
    config.baseUrl = 'https://api.uat.yourcompany.com';  // <-- REPLACE
    karate.log('Environment: UAT →', config.baseUrl);

  } else if (env === 'local') {
    config.baseUrl = 'http://localhost:8080';            // <-- REPLACE
    karate.log('Environment: LOCAL →', config.baseUrl);

  } else {
    karate.log('WARNING: Unknown env "' + env + '", falling back to SIT');
    config.baseUrl = 'https://api.sit.yourcompany.com';  // <-- REPLACE
  }

  // ---------------------------------------------------------------------------
  // Optional Bearer token (-Dbearer.token=<token>)
  // ---------------------------------------------------------------------------
  var bearerToken = java.lang.System.getProperty('bearer.token') || '';
  if (bearerToken && bearerToken.length > 0) {
    karate.configure('headers', { Authorization: 'Bearer ' + bearerToken });
    karate.log('Auth: Bearer token configured');
  } else {
    karate.log('Auth: No bearer token — proceeding without Authorization header');
  }

  // ---------------------------------------------------------------------------
  // SOCKS5h Proxy (for corporate network access behind SSH tunnel)
  // ---------------------------------------------------------------------------
  var proxyEnabled = java.lang.System.getProperty('karate.proxy.enabled');
  if (proxyEnabled === null || proxyEnabled === 'true') {
    var proxyHost = java.lang.System.getProperty('karate.proxy.host', '127.0.0.1');
    var proxyPort = java.lang.System.getProperty('karate.proxy.port', '8080');
    if (env === 'sit' || env === 'uat') {
      karate.configure('proxy', { uri: 'socks5h://' + proxyHost + ':' + proxyPort });
      karate.log('Proxy: SOCKS5h → ' + proxyHost + ':' + proxyPort +
                 ' (SSH tunnel — ensure ssh -ND 8080 is running)');
    }
  } else {
    karate.log('Proxy: Disabled via -Dkarate.proxy.enabled=false');
  }

  karate.log('Config loaded → baseUrl:', config.baseUrl, '| env:', config.env);
  karate.log('Dates → today:', config.todayDate, '| futureAnchor:',
             config.futureAnchorDate, '| end:', config.futureEndDate);
  karate.log('====================================================');

  return config;
}
```

### What to customize:

| Variable | What to change |
|----------|---------------|
| `baseUrl` | Your API base URL per environment |
| `merchantId`, `billerId` | Your test data constants |
| Custom test data | Add any IDs, tokens, or configs your API needs |
| Date offsets | Adjust `plusDays()` values to match your test data needs |

---

## 5. helpers.js — Shared Utility Functions

All feature files import this via `* def helpers = call read('classpath:features/common/helpers.js')`.

### Template:

```javascript
/**
 * helpers.js — Shared JavaScript utility functions.
 *
 * Usage in a feature file:
 *   * def helpers = call read('classpath:features/common/helpers.js')
 *   * def idKey   = helpers.uuid()
 *   * def futureDate = helpers.addDays(5)
 */
function fn() {
  var UUID      = Java.type('java.util.UUID');
  var LocalDate = Java.type('java.time.LocalDate');

  return {

    /**
     * Generate a random UUID string.
     */
    uuid: function() {
      return UUID.randomUUID().toString();
    },

    /**
     * Generate a unique idempotency key with an optional prefix.
     * @param {string} prefix - e.g. 'TC001'
     */
    idempotencyKey: function(prefix) {
      return (prefix || 'TEST') + '-' + UUID.randomUUID().toString();
    },

    /**
     * Return an ISO date (yyyy-MM-dd) N days from today.
     * @param {number} days - can be negative for past dates
     */
    addDays: function(days) {
      return LocalDate.now().plusDays(days || 0).toString();
    },

    /**
     * Generate a unique merchant-scoped user ID for test isolation.
     */
    testUserId: function() {
      return 'user_krt_' + UUID.randomUUID().toString().substring(0, 8);
    },

    /**
     * Generate a unique external reference ID.
     */
    testExternalRef: function(prefix) {
      return (prefix || 'ref') + '_krt_' + UUID.randomUUID().toString().substring(0, 8);
    },

    /**
     * Generate a unique consent ID.
     */
    testConsentId: function() {
      return 'consent_krt_' + UUID.randomUUID().toString().substring(0, 8);
    },

    /**
     * Build a minimal valid request body for your main endpoint.
     * REPLACE this with your own request builder.
     */
    validCreateRequest: function(merchantId, anchorDate, endDate) {
      return {
        merchantId: merchantId,
        // ... your request body fields ...
      };
    },
  };
}
```

### What to customize:

- Add **request body builders** specific to your API
- Add **test data generators** (user IDs, tokens, etc.)
- Keep the UUID and date utilities (they're universal)

---

## 6. Feature File Template — Pattern & Conventions

Every `.feature` file follows this pattern:

```gherkin
@suiteXX @feature-tag @FR-X
Feature: Suite XX - Feature Name
  TC-XXX:   Short description
  TC-XXX+1: Another description

  Background:
    * url baseUrl
    * header Content-Type = 'application/json'
    * def helpers = call read('classpath:features/common/helpers.js')

  # ==========================================================================
  # TC-XXX: Test Case Name
  # ==========================================================================
  @TC-XXX @smoke @positive @tag1 @tag2
  Scenario: TC-XXX Test Case Name
    * print '=== TC-XXX: Test Case Name ==='
    * print '>>> Scenario: The full scenario description goes here so anyone reading logs knows what this test does.'

    # Step 1: Setup / Create required resources
    * def uniqueId = helpers.uuid()
    Given path '/api/v1/resource'
    * def idemKey = helpers.idempotencyKey('TCXXX')
    And header X-Idempotency-Key = idemKey
    * def reqPayload =
      """
      {
        "field1": "#(uniqueId)",
        "field2": "#(someVariable)",
        ...
      }
      """
    And request reqPayload
    * karate.log('>>> REQUEST: POST ' + baseUrl + '/api/v1/resource' + ' | X-Idempotency-Key: ' + idemKey)
    * karate.log('>>> PAYLOAD =>', reqPayload)
    When method POST
    Then status 201
    And match response.status == 'SUCCESS'
    * def createdId = response.data.id
    * print '>>> Resource created:', createdId

    # Step 2: Retrieve and validate
    Given path '/api/v1/resource', createdId
    * karate.log('>>> REQUEST: GET ' + baseUrl + '/api/v1/resource/' + createdId)
    When method GET
    Then status 200
    And match response.status == 'SUCCESS'
    And match response.data.field1 == uniqueId
    * print '>>> ASSERTION: field1 correctly stored — expected:', uniqueId
    * print '>>> TC-XXX PASSED — description of what passed'
```

### Critical conventions:

| Rule | Why |
|------|-----|
| **Always log request URL** | Debugging failed tests is impossible without knowing what URL was called |
| **Always log payload** | `* karate.log('>>> PAYLOAD =>', reqPayload)` before every `When method` |
| **Assert before print** | Only print `ASSERTION` after a real `match` or `Then` assertion |
| **Scenario description in print** | `* print '>>> Scenario: ...'` so logs are self-documenting |
| **Unique idempotency keys per call** | Prevents 409 conflicts in the same scenario |
| **Unique profileId/ref per test** | Avoids collisions when running in parallel |

---

## 7. logback-test.xml — Logging Configuration

```xml
<?xml version="1.0" encoding="UTF-8"?>
<configuration>
    <!-- Console appender with color -->
    <appender name="STDOUT" class="ch.qos.logback.core.ConsoleAppender">
        <encoder>
            <pattern>%d{HH:mm:ss.SSS} [%thread] %-5level %logger{36} - %msg%n</pattern>
        </encoder>
    </appender>

    <!-- File appender for full logs -->
    <appender name="FILE" class="ch.qos.logback.core.FileAppender">
        <file>target/logs/api-tests.log</file>
        <encoder>
            <pattern>%d{yyyy-MM-dd HH:mm:ss.SSS} [%thread] %-5level %logger{36} - %msg%n</pattern>
        </encoder>
    </appender>

    <!-- Karate logging -->
    <logger name="com.intuit.karate" level="INFO"/>
    <logger name="karate" level="INFO"/>

    <root level="WARN">
        <appender-ref ref="STDOUT"/>
        <appender-ref ref="FILE"/>
    </root>
</configuration>
```

---

## 8. allure.properties

```properties
allure.results.directory=target/allure-results
```

---

## 9. .gitignore

```
# Maven
target/
*.class
*.jar

# IDE
.idea/
*.iml
.vscode/
*.swp

# OS
.DS_Store
Thumbs.db

# Logs
*.log
logs/

# Reports
target/karate-reports/
target/allure-results/
target/allure-report/
target/gatling/
```

---

## 10. Running Tests

### Commands:

```powershell
# All tests (default SIT environment)
mvn test

# Specific environment
mvn test -Puat
mvn test -Plocal
mvn test -Dkarate.env=sit

# Filter by tag (PowerShell — quote the argument)
mvn test "-Dkarate.tags=@smoke"
mvn test "-Dkarate.tags=@critical"
mvn test "-Dkarate.tags=@TC-001"
mvn test "-Dkarate.tags=@suite01"
mvn test "-Dkarate.tags=@positive,~@ignore"

# Run a single suite directory
mvn test -Dkarate.features=classpath:features/suite01-login

# Parallel execution
mvn test -Pparallel
mvn test -Pparallel -Dkarate.threads=10

# With bearer token
mvn test -Dbearer.token=eyJhbG...
```

### Reports:

| Report | Location | How |
|--------|----------|-----|
| Karate HTML | `target/karate-reports/karate-summary.html` | Auto-generated |
| Allure HTML | `target/allure-report/index.html` | `mvn allure:report` |
| Allure live | Browser | `mvn allure:serve` |
| JSON Lines | `target/karate-events.jsonl` | Auto on parallel run |
| Test logs | `target/logs/api-tests.log` | Auto-generated |

---

## 11. Tag Convention

Use consistent tags for filtering:

| Tag | Purpose |
|-----|---------|
| `@smoke` | Fast sanity checks — run on every commit |
| `@critical` | P0 — must always pass |
| `@positive` | Happy-path tests |
| `@negative` | Error / validation tests |
| `@TC-XXX` | Individual test case ID |
| `@suiteXX` | Suite-level grouping |
| `@ignore` | Skip this scenario |

---

## 12. Best Practices

1. **One assertion per feature step** — Don't cram everything into one match
2. **Use `* print` for documentation** — Anyone reading logs should understand what's being tested
3. **Create reusable request builders in helpers.js** — Avoid duplicating large JSON payloads
4. **Use `karate-config.js` for all environment-specific values** — Never hardcode URLs or IDs in feature files
5. **Use idempotency keys for all POST/PATCH** — Prevents duplicate processing side effects
6. **Tag tests properly** — Enables selective execution in CI/CD
7. **Log request URLs** — Critical for debugging failures
8. **Assert before printing** — Only claim PASSED after actual assertions pass
9. **Unique test data per scenario** — Use `helpers.uuid()` to avoid collisions
10. **Feature file per suite** — Group related tests in one feature file

---

## 13. Setup Steps for AI

When giving this guide to an AI to scaffold the project, tell it:

> "Create a complete Karate test automation project at `<path>` using the template structure in KARATE_FRAMEWORK_GUIDE.md.
> - My API base URL is: `https://api.sit.mycompany.com`
> - My main endpoints are: `POST /api/v1/orders`, `GET /api/v1/orders/{id}`, etc.
> - My test data constants are: `merchantId=xxx`, `billerId=yyy`
> - Create `pom.xml`, runners, `karate-config.js`, `helpers.js`, `logback-test.xml`, etc.
> - Create feature files for each endpoint group following the template pattern
> - Ensure all conventions are followed (URL logging, payload logging, assert before print, scenario descriptions)"

---

## 14. Quick Reference — Folder Structure Checklist

After scaffolding, verify all files exist:

```
✓ pom.xml
✓ README.md
✓ .gitignore
✓ resource/test-cases.md
✓ src/test/java/com/yourorg/yourproject/runner/KarateRunner.java
✓ src/test/java/com/yourorg/yourproject/runner/ParallelRunner.java
✓ src/test/resources/karate-config.js
✓ src/test/resources/logback-test.xml
✓ src/test/resources/allure.properties
✓ src/test/resources/features/common/helpers.js
✓ src/test/resources/features/suite01-xxx/xxx.feature
✓ src/test/resources/features/suite02-yyy/yyy.feature
```