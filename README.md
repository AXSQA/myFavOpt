# My Favorites Optimization — API Test Framework

Karate-based API test automation framework for the **My Favorites Optimization** project.

## APIs Covered

| API | Description | Method |
|-----|-------------|--------|
| Member GET /v2/member/favorites | Retrieve paginated favorites list (via WSDK) | GET |
| Member PUT /v1/member/favourite | Update favorite nickname (V1 API) | PUT |
| Member DELETE /v2/member/favorites | Remove a favorite (via WSDK) | DELETE |
| BO Service GET /v1/internal/billers | Get biller details by BO IDs | GET |
| BO Service GET /v1/internal/categories | Get biller category list | GET |

## Prerequisites

- **Java 21+**
- **Maven 3.9+**
- **SSH tunnel** (for SIT/UAT environments):

```powershell
ssh -i aws_sit.pem -L 8877:bo-service-api.sit.pay.axs.com.sg:443 ubuntu@10.112.21.99
```

## Quick Start

```powershell
# Run all tests (default SIT)
mvn test

# Specific environment
mvn test -Puat
mvn test -Plocal

# Filter by tag
mvn test "-Dkarate.tags=@smoke"
mvn test "-Dkarate.tags=@critical"

# With bearer token (if not auto-acquiring)
mvn test -Dbearer.token=eyJhbG...

# Parallel execution
mvn test -Pparallel
mvn test -Pparallel -Dkarate.threads=10

# Disable proxy (if not using SSH tunnel)
mvn test -Dkarate.proxy.enabled=false
```

## Project Structure

```
src/
├── test/
│   ├── java/com/axs/myfavopt/runner/
│   │   ├── KarateRunner.java           # Single-threaded runner
│   │   └── ParallelRunner.java          # Multi-threaded CI runner
│   └── resources/
│       ├── karate-config.js             # Global configuration
│       ├── logback-test.xml             # Logging config
│       ├── allure.properties            # Allure reporting
│       └── features/
│           ├── common/
│           │   └── helpers.js           # Shared utilities
│           ├── suite01-favorites/       # Favorites CRUD tests
│           ├── suite02-biller-service/  # BO Service tests
│           └── ...
```

## Reports

| Report | Command |
|--------|---------|
| Karate HTML | Auto at `target/karate-reports/karate-summary.html` |
| Allure HTML | `mvn allure:report` → `target/allure-report/index.html` |
| Allure Live | `mvn allure:serve` |
| Test Logs | `target/logs/myfavopt-api-tests.log` |

## Test Data

Three types of BOs are used:
- **Static BO** (20149001 — Courts): Simple bill payment
- **Dynamic BO** (20012002 — Housing): Variable amount
- **Interactive BO** (20168002 — Insurance): Agent-type BO with form fields

## Conventions

- All feature files log request URL + payload before each call
- Unique idempotency keys for all POST/PUT/DELETE operations
- Assertions before PASSED print statements
- Suite grouping: `@suite01-fav`, `@suite02-bo`, etc.
- Tagging: `@smoke`, `@critical`, `@positive`, `@negative`, `@TC-XXX`