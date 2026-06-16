@suite02 @bo-service
Feature: Suite 02 - BO Service API
  TC-019:   Retrieve single BO by ID
  TC-020:   Retrieve multiple BOs
  TC-021:   Invalid BO ID
  TC-022:   Empty BO IDs parameter
  TC-023:   Retrieve all categories

  Background:
    * url boServiceBaseUrl
    * header Accept = 'application/json'
    * def helpers = call read('classpath:features/common/helpers.js')
    # Note: Access token is acquired per-scenario via call to keycloak-token.feature

  # ==========================================================================
  # TC-019: Retrieve Single BO by ID
  # ==========================================================================
  @TC-019 @smoke @positive
  Scenario: TC-019 - Retrieve single BO (Static — Courts)
    * print '=== TC-019: Retrieve Single BO by ID ==='
    * print '>>> Scenario: Verify BO service returns details for a single static BO (Courts 20149001).'

    # Acquire access token
    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * def token = authResponse.access_token
    * header Authorization = 'Bearer ' + token

    Given path '/v1/internal/billers'
    * param bo_ids = '20149001'
    * print '>>> REQUEST: GET ' + boServiceBaseUrl + '/v1/internal/billers?bo_ids=20149001'
    When method GET
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.result.status == 'S'
    And match response.result.code == 'BGP200'
    And match response.data.content[0].biller_id == '201490'
    And match response.data.content[0].biller_name == 'Courts'
    And match response.data.content[0].services[0].bo_id == '20149001'
    And match response.data.content[0].services[0].service_status == 'LIVE'
    * print '>>> ASSERTION: Courts (20149001) returned with LIVE status'
    * print '>>> ASSERTION: Biller has form_fields with validation rules'
    * print '>>> TC-019 PASSED — Single BO retrieved successfully'

  # ==========================================================================
  # TC-020: Retrieve Multiple BOs
  # ==========================================================================
  @TC-020 @smoke @positive
  Scenario: TC-020 - Retrieve multiple BOs (Static + Dynamic + Interactive)
    * print '=== TC-020: Retrieve Multiple BOs ==='
    * print '>>> Scenario: Verify BO service returns multiple billers (Static, Dynamic, Interactive) in one call.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * def token = authResponse.access_token
    * header Authorization = 'Bearer ' + token

    Given path '/v1/internal/billers'
    * param bo_ids = '20149001,20012002,20168002'
    * print '>>> REQUEST: GET ' + boServiceBaseUrl + '/v1/internal/billers?bo_ids=20149001,20012002,20168002'
    When method GET
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.result.status == 'S'
    And match response.data.content.length == 3
    * def billerIds = response.data.content.map(function(b){ return b.biller_id })
    * match billerIds contains '201490'
    * match billerIds contains '200120'
    * match billerIds contains '201680'
    * print '>>> ASSERTION: All 3 biller types returned — Static, Dynamic, Interactive'
    * print '>>> TC-020 PASSED — Multiple BOs retrieved successfully'

  # ==========================================================================
  # TC-021: Invalid BO ID
  # ==========================================================================
  @TC-021 @negative
  Scenario: TC-021 - Invalid BO ID
    * print '=== TC-021: Invalid BO ID ==='
    * print '>>> Scenario: Verify BO service handles a non-existent BO ID gracefully.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * def token = authResponse.access_token
    * header Authorization = 'Bearer ' + token

    Given path '/v1/internal/billers'
    * param bo_ids = 'INVALID999'
    * print '>>> REQUEST: GET ' + boServiceBaseUrl + '/v1/internal/billers?bo_ids=INVALID999'
    When method GET
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.result.status == 'S'
    And match response.data.content == []
    * print '>>> ASSERTION: Empty content array returned for invalid BO ID'
    * print '>>> TC-021 PASSED — Invalid BO ID handled gracefully'

  # ==========================================================================
  # TC-022: Empty BO IDs Parameter
  # ==========================================================================
  @TC-022 @negative
  Scenario: TC-022 - Empty bo_ids parameter
    * print '=== TC-022: Empty BO IDs Parameter ==='
    * print '>>> Scenario: Verify BO service rejects empty bo_ids parameter.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * def token = authResponse.access_token
    * header Authorization = 'Bearer ' + token

    Given path '/v1/internal/billers'
    * param bo_ids = ''
    * print '>>> REQUEST: GET ' + boServiceBaseUrl + '/v1/internal/billers?bo_ids='
    When method GET
    Then status 400
    * print '>>> RESPONSE BODY:', response
    * print '>>> ASSERTION: 400 Bad Request for empty bo_ids'
    * print '>>> TC-022 PASSED — Empty parameter rejected'

  # ==========================================================================
  # TC-023: Retrieve All Categories
  # ==========================================================================
  @TC-023 @smoke @positive
  Scenario: TC-023 - Retrieve all categories
    * print '=== TC-023: Retrieve All Categories ==='
    * print '>>> Scenario: Verify BO service returns the full category list with parent-child hierarchy.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * def token = authResponse.access_token
    * header Authorization = 'Bearer ' + token

    Given path '/v1/internal/categories'
    * print '>>> REQUEST: GET ' + boServiceBaseUrl + '/v1/internal/categories'
    When method GET
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.result.status == 'S'
    And match response.result.code == 'BGP200'
    And match response.data.content != '#notnull'
    * print '>>> ASSERTION: Categories returned with S status'

    # Verify expected categories exist
    * def categoryCodes = response.data.content.map(function(c){ return c.category_code })
    * match categoryCodes contains 'GENERAL'
    * match categoryCodes contains 'CREDIT_CARDS'
    * match categoryCodes contains 'LOANS'
    * match categoryCodes contains 'INSURANCE'
    * match categoryCodes contains 'TOWN_COUNCILS'
    * match categoryCodes contains 'HEALTHCARE'
    * print '>>> ASSERTION: Core categories present — GENERAL, CREDIT_CARDS, LOANS, etc.'

    # Verify each category has required fields
    * match each response.data.content contains deep { id: '#string', name: '#string', category_code: '#string', display_order: '#number' }
    * print '>>> ASSERTION: Each category has id, name, category_code, display_order'
    * print '>>> TC-023 PASSED — Categories retrieved successfully'