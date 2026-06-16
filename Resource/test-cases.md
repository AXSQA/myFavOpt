# My Favorites Optimization — Test Cases

## Overview

| Item | Description |
|------|-------------|
| **API Name** | Favourite Billers API |
| **BFF Base URL** | `https://mstation-bff.svc.sit.pay.axs.com.sg:8443` |
| **BFF Path** | `POST /v1/bff/favourites` |
| **Content-Type** | `application/json` |
| **Authentication** | Bearer JWT |
| **Backend Calls** | Member Service `GET /v2/member/favorites` + BO Service `GET /v1/internal/billers` + BO Service `GET /v1/internal/categories` |

> **Note:** The mobile app (Flutter) calls only `POST /v1/bff/favourites`. The BFF internally orchestrates calls to Member Service (favorites list) and BO Service (biller details + categories).

---

## Test Data Strategy

Three BO types are used for testing (per TD review):

| Type | BO ID | Biller | Characteristics |
|------|-------|--------|----------------|
| **Static** | 20149001 | Courts | Fixed amount, simple bill payment |
| **Dynamic** | 20012002 | Housing (HDB) | Variable amount, form fields |
| **Interactive** | 20168002 | Insurance | Agent-type, multiple form fields, complex |

---

## Test Case Matrix

### Suite 01: BFF Favourites API — `POST /v1/bff/favourites`

#### TC-001: Happy Path — Retrieve Favourites Successfully (First Page)

| Field | Value |
|-------|-------|
| **Description** | Verify BFF returns paginated favorites list with BO details and categories |
| **Tags** | `@smoke` `@critical` `@positive` `@suite01` |
| **Precondition** | Member has at least 10 stored favorites across Static/Dynamic/Interactive BOs |
| **Request Body** | `page_size=10`, `page_index=0`, valid `member_uid`, valid `member_email` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `response.result.status == "S"` |
| | 2. `response.data.favourites` is a non-empty array |
| | 3. Each favourite has: `biller_id`, `biller_name`, `category_code`, `amount`, `masked_account_no` |
| | 4. `response.data.has_next` is boolean |
| | 5. `response.data.last_updated` is a valid ISO timestamp |
| | 6. BO details are enriched (e.g. `biller_status`, `service_name`) |
| | 7. Categories are resolved to human-readable names |

#### TC-002: Happy Path — Retrieve Second Page

| Field | Value |
|-------|-------|
| **Description** | Verify pagination works correctly |
| **Tags** | `@smoke` `@positive` `@suite01` |
| **Precondition** | Member has enough favorites to span >10 records |
| **Request Body** | `page_size=10`, `page_index=1`, same `member_uid` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. Response returns different records than page 0 |
| | 2. `has_next` correctly indicates whether more pages exist |
| | 3. No duplicate records across pages |

#### TC-003: Empty Favourites List

| Field | Value |
|-------|-------|
| **Description** | Verify BFF handles empty favorites list gracefully |
| **Tags** | `@positive` `@edge` `@suite01` |
| **Precondition** | Member has zero stored favorites |
| **Request Body** | Normal request with `member_uid` of member with no favorites |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `response.result.status == "S"` |
| | 2. `response.data.favourites` is an empty array `[]` |
| | 3. `has_next == false` |

#### TC-004: Single Record in Last Page

| Field | Value |
|-------|-------|
| **Description** | Verify BFF handles the last page with fewer records than page_size |
| **Tags** | `@positive` `@edge` `@suite01` |
| **Precondition** | Number of favorites is not a multiple of page_size |
| **Request Body** | `page_size=10`, `page_index=last` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `response.data.favourites` has fewer records than `page_size` |
| | 2. `has_next == false` |

#### TC-005: Last Update Filter — Incremental Sync

| Field | Value |
|-------|-------|
| **Description** | Verify `last_update` filter returns only changed favorites since timestamp |
| **Tags** | `@positive` `@suite01` |
| **Precondition** | Member has favorites; some were added/updated after a known timestamp |
| **Request Body** | `last_update` set to a past ISO timestamp |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. Only favorites modified after `last_update` are returned |

#### TC-006: All BO Types Present in Response

| Field | Value |
|-------|-------|
| **Description** | Verify Static, Dynamic, and Interactive BOs are all handled correctly |
| **Tags** | `@positive` `@suite01` |
| **Precondition** | Member has at least one of each BO type in favorites |
| **Request Body** | Normal request |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. Each BO type is returned with correct structure |
| | 2. Static BOs have `biller_status == "LIVE"` |
| | 3. Form fields are present for Dynamic/Interactive BOs |

#### TC-007: Invalid Authentication — Missing/Expired JWT

| Field | Value |
|-------|-------|
| **Description** | Verify BFF rejects requests with missing or expired Bearer token |
| **Tags** | `@negative` `@security` `@suite01` |
| **Request Body** | Normal request |
| **Headers** | No `Authorization` header OR expired token |
| **Expected Status** | `401 Unauthorized` |
| **Assertions** | 1. Response contains appropriate error message/code |

#### TC-008: Invalid Request Body — Missing Required Fields

| Field | Value |
|-------|-------|
| **Description** | Verify BFF validates required fields in request body |
| **Tags** | `@negative` `@validation` `@suite01` |
| **Variations** | 1. Missing `member_uid` |
| | 2. Missing `request_id` |
| | 3. Missing `platform_type` |
| | 4. Missing `page_size` / `page_index` |
| | 5. Empty body `{}` |
| **Expected Status** | `400 Bad Request` |
| **Assertions** | 1. Response contains validation error details |

#### TC-009: Invalid Field Values — Negative Page Index

| Field | Value |
|-------|-------|
| **Description** | Verify BFF handles negative page index |
| **Tags** | `@negative` `@validation` `@suite01` |
| **Request Body** | `page_index=-1` |
| **Expected Status** | `400 Bad Request` |
| **Assertions** | 1. Appropriate validation error returned |

#### TC-010: Zero Records Requested — Page Size = 0

| Field | Value |
|-------|-------|
| **Description** | Verify BFF handles page_size=0 |
| **Tags** | `@negative` `@edge` `@suite01` |
| **Request Body** | `page_size=0` |
| **Expected Status** | `400 Bad Request` OR `200` with empty results |
| **Assertions** | 1. Response is handled gracefully (no crash) |

#### TC-011: Large Page Size

| Field | Value |
|-------|-------|
| **Description** | Verify BFF handles large page size |
| **Tags** | `@negative` `@edge` `@suite01` |
| **Request Body** | `page_size=999` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. All favourites returned (within system limit) |
| | 2. Response is within acceptable size/performance bounds |

#### TC-012: Invalid Platform Type

| Field | Value |
|-------|-------|
| **Description** | Verify BFF handles unexpected platform_type |
| **Tags** | `@negative` `@validation` `@suite01` |
| **Request Body** | `platform_type: "UNKNOWN"` |
| **Expected Status** | `400 Bad Request` OR `200` with degraded response |

#### TC-013: BO Service Down — Degraded Response

| Field | Value |
|-------|-------|
| **Description** | Verify BFF gracefully degrades when BO service is unreachable |
| **Tags** | `@negative` `@resilience` `@suite01` |
| **Precondition** | BO Service unavailable (simulated via tunnel kill) |
| **Expected Status** | `200 OK` (degraded) |
| **Assertions** | 1. Favorites data is still returned (from member service cache) |
| | 2. BO enrichment fields may be empty/null |
| | 3. Response includes fallback indicator |

#### TC-014: Member Service Down — Graceful Error

| Field | Value |
|-------|-------|
| **Description** | Verify BFF returns appropriate error when Member Service is down |
| **Tags** | `@negative` `@resilience` `@suite01` |
| **Precondition** | Member Service (WSDK) unavailable |
| **Expected Status** | `502 Bad Gateway` or appropriate error |
| **Assertions** | 1. Response contains meaningful error message |

#### TC-015: Duplicate Request ID — Idempotency

| Field | Value |
|-------|-------|
| **Description** | Verify BFF handles duplicate `request_id` (idempotency if supported) |
| **Tags** | `@negative` `@suite01` |
| **Request Body** | Same `request_id` sent twice |
| **Expected Status** | `200 OK` both times (no duplicate processing) |

#### TC-016: Very Long Description in Favourite

| Field | Value |
|-------|-------|
| **Description** | Verify BFF handles favorite with very long description/nickname |
| **Tags** | `@negative` `@edge` `@suite01` |
| **Precondition** | A favorite with a 500+ char description exists in the member's list |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. Description is truncated or returned in full without error |

#### TC-017: Member with >100 Favourites

| Field | Value |
|-------|-------|
| **Description** | Verify BFF handles members with many favorites efficiently |
| **Tags** | `@performance` `@suite01` |
| **Precondition** | Member has >100 stored favorites |
| **Request Body** | `page_size=10`, iterate pages |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. All pages are accessible via `page_index` |
| | 2. Response time is within acceptable threshold |

#### TC-018: Device Metadata Propagation

| Field | Value |
|-------|-------|
| **Description** | Verify device metadata fields are accepted |
| **Tags** | `@positive` `@suite01` |
| **Variations** | 1. `platform_type: ANDROID` with `device_model=SamsungS24` |
| | 2. `platform_type: IOS` with `device_model=iPhone15` |
| | 3. Different `app_version` values |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. Request accepted regardless of device metadata values |

---

### Suite 02: BO Service — GET /v1/internal/billers

#### TC-019: Retrieve Single BO by ID

| Field | Value |
|-------|-------|
| **Description** | Verify BO service returns details for a single BO ID |
| **Tags** | `@smoke` `@positive` `@suite02` |
| **Query** | `bo_ids=20149001` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `response.result.status == "S"` |
| | 2. `response.data.content` has 1 item |
| | 3. `biller_id == "201490"`, `biller_name == "Courts"` |
| | 4. `services[0].bo_id == "20149001"` |
| | 5. Form fields are present with validation regex |

#### TC-020: Retrieve Multiple BOs

| Field | Value |
|-------|-------|
| **Description** | Verify BO service returns multiple billers in one call |
| **Tags** | `@smoke` `@positive` `@suite02` |
| **Query** | `bo_ids=20149001,20012002,20168002` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `response.data.content` has 3 items |
| | 2. Each item has unique `biller_id` |
| | 3. Static, Dynamic, and Interactive types all returned |

#### TC-021: Invalid BO ID

| Field | Value |
|-------|-------|
| **Description** | Verify BO service handles invalid/non-existent BO ID |
| **Tags** | `@negative` `@suite02` |
| **Query** | `bo_ids=INVALID123` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `response.result.status == "S"` |
| | 2. `response.data.content` is empty array |

#### TC-022: Empty BO IDs Parameter

| Field | Value |
|-------|-------|
| **Description** | Verify BO service handles empty bo_ids |
| **Tags** | `@negative` `@suite02` |
| **Query** | `bo_ids=` |
| **Expected Status** | `400 Bad Request` |

---

### Suite 02b: BO Service — GET /v1/internal/categories

#### TC-023: Retrieve All Categories

| Field | Value |
|-------|-------|
| **Description** | Verify BO service returns the full category list |
| **Tags** | `@smoke` `@positive` `@suite02` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `response.result.status == "S"` |
| | 2. `response.data.content` is a non-empty array |
| | 3. Contains expected categories: GENERAL, CREDIT_CARDS, LOANS, etc. |
| | 4. Each category has: `id`, `name`, `category_code`, `display_order` |
| | 5. Parent-child relationships are correct |

---

### Suite 03: Auth (Keycloak Token Acquisition)

#### TC-024: Acquire Access Token

| Field | Value |
|-------|-------|
| **Description** | Verify Keycloak issues a valid access token for BO service calls |
| **Tags** | `@smoke` `@positive` `@suite03` |
| **Grant Type** | `client_credentials` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `access_token` is a non-empty JWT string |
| | 2. `expires_in == 300` |
| | 3. `token_type == "Bearer"` |

#### TC-025: Invalid Client Credentials

| Field | Value |
|-------|-------|
| **Description** | Verify Keycloak rejects invalid client credentials |
| **Tags** | `@negative` `@suite03` |
| **Client Secret** | Wrong secret |
| **Expected Status** | `401 Unauthorized` |

---

### Suite 04: WSDK Member Service (Direct)

#### TC-026: GET /v2/member/favorites — Direct WSDK Call

| Field | Value |
|-------|-------|
| **Description** | Verify Member Service returns favorites list via WSDK endpoint |
| **Tags** | `@smoke` `@positive` `@suite04` |
| **Headers** | `method=GET`, `url=https://mstation-mem-svc.sit.pay.axs.com.sg:8443/v2/member/favorites` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. Response is an array of favorite records |
| | 2. Each record has: `billerId`, `description`, `maskedAccountNo`, `maskedType` |
| | 3. Records are paginated |

#### TC-027: PUT /v1/member/favourite — Update Nickname (V1 API)

| Field | Value |
|-------|-------|
| **Description** | Verify nickname update works via V1 Member API |
| **Tags** | `@positive` `@suite04` |
| **Request Body** | `biller_id`, `description` (new nickname), `masked_type`, `account_number` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. Status indicates success |

#### TC-028: DELETE /v2/member/favorites — Remove Favorite

| Field | Value |
|-------|-------|
| **Description** | Verify favorite deletion via V2 Member API |
| **Tags** | `@positive` `@suite04` |
| **Request Body** | `biller_id`, `masked_type`, `account_number` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. Status indicates success |
| | 2. Subsequent GET does not include deleted record |

---

## Tag Convention

| Tag | Usage |
|-----|-------|
| `@smoke` | Fast sanity checks — run on every commit |
| `@critical` | P0 — must always pass |
| `@positive` | Happy-path tests |
| `@negative` | Error / validation tests |
| `@edge` | Edge case / boundary tests |
| `@security` | Authentication / authorization tests |
| `@validation` | Input validation tests |
| `@resilience` | Degraded mode / downstream failure tests |
| `@performance` | Performance / large data tests |
| `@suite01` | BFF Favourites API tests |
| `@suite02` | BO Service tests |
| `@suite03` | Auth / Keycloak tests |
| `@suite04` | WSDK Member Service tests |
| `@TC-XXX` | Individual test case ID |

### Suite 05: WSDK API Gateway — Favorites Enrichment (Additional APIs)

#### TC-029: POST /wSDK/api_gateway/v1/favorites/favorites-enriched.php — Enrich Favorites

| Field | Value |
|-------|-------|
| **Description** | Verify WSDK enrichment endpoint validates and enriches favorite bills with transaction keys and endpoints |
| **Tags** | `@smoke` `@positive` `@suite05` |
| **Auth** | Bearer JWT |
| **Request Body** | Array of encrypted favorite details (billerId, encryptedAccountNo, maskedAccountNo, amount, encryptedTxnDetails, description, txnDetailsKeyTag) |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. Response is an array of standard envelopes |
| | 2. Each envelope has: `status`, `code`, `data` |
| | 3. For valid billers: `status == "success"`, `code == "WE000"` |
| | 4. Enriched data includes: `billerName`, `billCheckEndpoint`, `txnDetailsKeyTag` |

#### TC-030: Favorites Enrichment — Terminated Biller

| Field | Value |
|-------|-------|
| **Description** | Verify enrichment returns WE011 for terminated billers |
| **Tags** | `@negative` `@suite05` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `status == "fail"`, `code == "WE011"` |
| | 2. Data contains appropriate message |

#### TC-031: POST /wSDK/api_gateway/public/fav-bill-check.php — Bill Precheck (Static)

| Field | Value |
|-------|-------|
| **Description** | Verify bill precheck for a static-amount BO (e.g., Courts) |
| **Tags** | `@smoke` `@positive` `@suite05` |
| **Auth** | Bearer JWT |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `status == "success"`, `code == "WF000"` |
| | 2. Data indicates static amount (user enters amount manually) |

#### TC-032: Bill Precheck — Interactive BO (Redirect)

| Field | Value |
|-------|-------|
| **Description** | Verify bill precheck returns redirect for interactive BOs |
| **Tags** | `@positive` `@suite05` |
| **Request** | Interactive BO (e.g., Insurance 20168002) |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `status == "success"`, `code == "WF020"` |
| | 2. `data.redirect` contains `url`, `method`, `formData` |

#### TC-033: Bill Precheck — Invalid Biller ID

| Field | Value |
|-------|-------|
| **Description** | Verify precheck returns WF010 for invalid biller |
| **Tags** | `@negative` `@suite05` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `status == "fail"`, `code == "WF010"` |
| | 2. Appropriate error message |

#### TC-034: Bill Precheck — Missing Session ID (Optional)

| Field | Value |
|-------|-------|
| **Description** | Verify precheck works without X-Session-ID header |
| **Tags** | `@positive` `@suite05` |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. Cart checks (alreadyInCart, cartCompatible) are skipped |
| | 2. Core bill validation still works |

#### TC-035: POST /wSDK/api_gateway/public/fav-add-cart.php — Add to Cart

| Field | Value |
|-------|-------|
| **Description** | Verify adding a validated bill to the payment cart |
| **Tags** | `@smoke` `@positive` `@suite05` |
| **Auth** | Bearer JWT |
| **Header** | X-Session-ID (required for cart) |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `status == "success"`, `code == "WC000"` |
| | 2. `data.itemsInCart` is a positive integer |
| | 3. `data.totalAmount` is present |

#### TC-036: Add to Cart — Cart Full (Max 8)

| Field | Value |
|-------|-------|
| **Description** | Verify cart rejects when max 8 items already in cart |
| **Tags** | `@negative` `@suite05` |
| **Precondition** | Cart already has 8 items |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. `status == "fail"`, `code == "WC010"` |
| | 2. Message indicates cart limit |

#### TC-037: Add to Cart — Missing X-Session-ID

| Field | Value |
|-------|-------|
| **Description** | Verify cart requires X-Session-ID header |
| **Tags** | `@negative` `@validation` `@suite05` |
| **Expected Status** | `400 Bad Request` or `403 Forbidden` |

#### TC-038: Favorites Enrichment — All Valid Billers

| Field | Value |
|-------|-------|
| **Description** | Verify enrichment with all 3 BO types (Static, Dynamic, Interactive) |
| **Tags** | `@positive` `@suite05` |
| **Request** | Array of 3 items — one per BO type |
| **Expected Status** | `200 OK` |
| **Assertions** | 1. All 3 items return `status == "success"`, `code == "WE000"` |
| | 2. Each item has `billCheckEndpoint` |

---

## Assumptions & Open Items

1. **Member test accounts** — Hao Xinxing to provide test accounts with varying favorite data profiles
2. **Top 20 BOs** — Shero to provide list of top 20 BOs for comprehensive testing
3. **SIT test data** — Reuse from migration test cases for the My Favourite list data
4. **BFF response structure** — Actual response JSON schema to be confirmed with BFF TD
5. **Feature flag** — Controlled release with feature on/off flag for whitelisted PROD users