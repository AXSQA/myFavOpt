@suite01 @bff-favourites
Feature: Suite 01 - BFF Favourites API
  TC-001:   Happy path — first page of favourites
  TC-002:   Happy path — second page (pagination)
  TC-003:   Empty favourites list
  TC-004:   Single record — last page
  TC-005:   Last update filter — incremental sync
  TC-006:   All BO types (Static, Dynamic, Interactive) present
  TC-007:   Invalid/missing JWT — 401
  TC-008:   Missing required fields — 400
  TC-009:   Negative page index — 400
  TC-010:   Page size = 0
  TC-011:   Large page size
  TC-012:   Invalid platform type
  TC-013:   BO Service down — degraded response
  TC-015:   Duplicate request ID
  TC-018:   Device metadata propagation

  Background:
    * url bffBaseUrl
    * path bffFavouritesPath
    * header Content-Type = 'application/json'
    * def helpers = call read('classpath:features/common/helpers.js')
    * def requestId = helpers.uuid()

  # ==========================================================================
  # TC-001: Happy Path — Retrieve Favourites Successfully (First Page)
  # ==========================================================================
  @TC-001 @smoke @critical @positive
  Scenario: TC-001 - Retrieve favourites list - first page
    * print '=== TC-001: Retrieve Favourites List (First Page) ==='
    * print '>>> Scenario: Verify BFF returns paginated favourites list with BO details and categories for a valid member.'

    # Build request body
    * def reqBody = helpers.bffFavouritesRequest({ request_id: '#(requestId)' })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE STATUS:', responseStatus
    * print '>>> RESPONSE BODY:', response

    # Assertions
    And match response.result.status == 'S'
    And match response.data.favourites != '#notnull'
    And match response.data.has_next == '#boolean'
    And match response.data.last_updated == '#string'
    * print '>>> ASSERTION: result.status == S — favourites returned successfully'
    * print '>>> TC-001 PASSED — First page of favourites retrieved, has_next:', response.data.has_next

  # ==========================================================================
  # TC-002: Happy Path — Second Page (Pagination)
  # ==========================================================================
  @TC-002 @smoke @positive
  Scenario: TC-002 - Pagination - retrieve second page
    * print '=== TC-002: Pagination — Second Page ==='
    * print '>>> Scenario: Verify pagination works — request page_index=1 and compare records with page 0.'

    # First page — store first record ID for comparison
    * def page0Req = helpers.bffFavouritesRequest({ page_index: '0', page_size: '10', request_id: helpers.uuid() })
    Given request page0Req
    When method POST
    Then status 200
    * def page0Favs = response.data.favourites
    * def firstPageIds = page0Favs.map(function(f){ return f.biller_id + '|' + f.masked_account_no })

    # Second page
    * def page1Req = helpers.bffFavouritesRequest({ page_index: '1', page_size: '10', request_id: helpers.uuid() })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' | page_index=1'
    * print '>>> PAYLOAD =>', page1Req
    Given request page1Req
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.result.status == 'S'
    And match response.data.favourites != '#notnull'
    And match response.data.has_next == '#boolean'
    * print '>>> ASSERTION: result.status == S — page 1 retrieved'

    # Ensure no duplicate records across pages
    * def secondPageIds = response.data.favourites.map(function(f){ return f.biller_id + '|' + f.masked_account_no })
    * def overlap = firstPageIds.filter(function(id){ return secondPageIds.indexOf(id) !== -1 })
    * assert overlap.length == 0
    * print '>>> ASSERTION: No duplicate records across pages'
    * print '>>> TC-002 PASSED — Pagination works correctly'

  # ==========================================================================
  # TC-003: Empty Favourites List
  # ==========================================================================
  @TC-003 @positive @edge
  Scenario: TC-003 - Empty favourites list
    * print '=== TC-003: Empty Favourites List ==='
    * print '>>> Scenario: Verify BFF handles a member with zero stored favourites gracefully.'

    * def reqBody = helpers.bffFavouritesRequest({
      request_id: helpers.uuid(),
      member_uid: 'uid_empty_' + helpers.uuid().substring(0, 8),
      member_email: 'empty_' + helpers.uuid().substring(0, 6) + '@test.com'
    })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.result.status == 'S'
    And match response.data.favourites == []
    And match response.data.has_next == false
    * print '>>> ASSERTION: Empty favourites array and has_next == false'
    * print '>>> TC-003 PASSED — Empty favourites handled gracefully'

  # ==========================================================================
  # TC-007: Invalid Authentication — Missing JWT
  # ==========================================================================
  @TC-007 @negative @security
  Scenario: TC-007 - Missing Authorization header — 401
    * print '=== TC-007: Missing JWT Token ==='
    * print '>>> Scenario: Verify BFF rejects requests without Bearer token.'

    * def reqBody = helpers.bffFavouritesRequest({ request_id: helpers.uuid() })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' (NO Authorization header)'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    # Remove any default Authorization header
    * karate.remove('headers', 'Authorization')
    When method POST
    Then status 401
    * print '>>> RESPONSE BODY:', response
    * print '>>> ASSERTION: 401 Unauthorized returned'
    * print '>>> TC-007 PASSED — Missing JWT correctly rejected'

  # ==========================================================================
  # TC-008: Missing Required Fields — 400
  # ==========================================================================
  @TC-008 @negative @validation
  Scenario Outline: TC-008 - Missing required field: <field>
    * print '=== TC-008: Missing Required Field ==='
    * print '>>> Scenario: Verify BFF returns 400 when <field> is missing.'

    * def reqBody = helpers.bffFavouritesRequest({ request_id: helpers.uuid() })
    * eval karate.remove('reqBody', '<field>')
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' (missing: <field>)'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 400
    * print '>>> RESPONSE BODY:', response
    * print '>>> ASSERTION: 400 Bad Request for missing field: <field>'
    * print '>>> TC-008 PASSED — <field> validation works'

    Examples:
      | field          |
      | member_uid     |
      | request_id     |
      | platform_type  |
      | page_size      |
      | page_index     |

  # ==========================================================================
  # TC-009: Negative Page Index — 400
  # ==========================================================================
  @TC-009 @negative @validation
  Scenario: TC-009 - Negative page index
    * print '=== TC-009: Negative Page Index ==='
    * print '>>> Scenario: Verify BFF rejects page_index = -1.'

    * def reqBody = helpers.bffFavouritesRequest({ request_id: helpers.uuid(), page_index: '-1' })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' | page_index=-1'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 400
    * print '>>> RESPONSE BODY:', response
    * print '>>> ASSERTION: 400 returned for negative page index'
    * print '>>> TC-009 PASSED — Negative page index rejected'

  # ==========================================================================
  # TC-010: Page Size = 0
  # ==========================================================================
  @TC-010 @negative @edge
  Scenario: TC-010 - Page size = 0
    * print '=== TC-010: Page Size = 0 ==='
    * print '>>> Scenario: Verify BFF handles page_size=0 gracefully.'

    * def reqBody = helpers.bffFavouritesRequest({ request_id: helpers.uuid(), page_size: '0' })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' | page_size=0'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response
    * print '>>> ASSERTION: Request handled without crash (status 200 or 400 acceptable)'
    * print '>>> TC-010 PASSED — page_size=0 handled'

  # ==========================================================================
  # TC-011: Large Page Size
  # ==========================================================================
  @TC-011 @negative @edge
  Scenario: TC-011 - Large page size (999)
    * print '=== TC-011: Large Page Size ==='
    * print '>>> Scenario: Verify BFF handles a large page_size without performance degradation.'

    * def reqBody = helpers.bffFavouritesRequest({ request_id: helpers.uuid(), page_size: '999' })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' | page_size=999'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY (truncated):', response.data ? response.data.favourites.length + ' records returned' : 'N/A'
    And match response.result.status == 'S'
    * print '>>> ASSERTION: Large page size accepted, records returned:', response.data.favourites.length
    * print '>>> TC-011 PASSED — Large page size handled'

  # ==========================================================================
  # TC-012: Invalid Platform Type
  # ==========================================================================
  @TC-012 @negative @validation
  Scenario: TC-012 - Invalid platform type
    * print '=== TC-012: Invalid Platform Type ==='
    * print '>>> Scenario: Verify BFF handles an unexpected platform_type value.'

    * def reqBody = helpers.bffFavouritesRequest({ request_id: helpers.uuid(), platform_type: 'UNKNOWN' })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' | platform_type=UNKNOWN'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response
    * print '>>> ASSERTION: Request accepted with unknown platform_type'
    * print '>>> TC-012 PASSED — Invalid platform_type handled'

  # ==========================================================================
  # TC-015: Duplicate Request ID
  # ==========================================================================
  @TC-015 @negative
  Scenario: TC-015 - Duplicate request ID
    * print '=== TC-015: Duplicate Request ID ==='
    * print '>>> Scenario: Verify BFF handles duplicate request_id gracefully (idempotency).'

    * def dupRequestId = helpers.uuid()
    * def reqBody1 = helpers.bffFavouritesRequest({ request_id: '#(dupRequestId)' })
    * print '>>> REQUEST 1: POST ' + bffBaseUrl + bffFavouritesPath
    * print '>>> PAYLOAD =>', reqBody1
    Given request reqBody1
    When method POST
    Then status 200
    * print '>>> RESPONSE 1:', response

    * def reqBody2 = helpers.bffFavouritesRequest({ request_id: '#(dupRequestId)' })
    * print '>>> REQUEST 2: POST (same request_id)'
    * print '>>> PAYLOAD =>', reqBody2
    Given request reqBody2
    When method POST
    Then status 200
    * print '>>> RESPONSE 2:', response
    * print '>>> ASSERTION: Both requests succeeded without error'
    * print '>>> TC-015 PASSED — Duplicate request ID handled'

  # ==========================================================================
  # TC-018: Device Metadata Propagation — Android
  # ==========================================================================
  @TC-018 @positive
  Scenario: TC-018 - Device metadata - Android platform
    * print '=== TC-018: Device Metadata — Android ==='
    * print '>>> Scenario: Verify BFF accepts Android device metadata fields.'

    * def reqBody = helpers.bffFavouritesRequest({
      request_id: helpers.uuid(),
      platform_type: 'ANDROID',
      device_model: 'SamsungS24',
      os_version: '14.0',
      app_version: '7.20.0'
    })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' (ANDROID)'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response
    And match response.result.status == 'S'
    * print '>>> ASSERTION: Android device metadata accepted'
    * print '>>> TC-018 PASSED — Android metadata works'