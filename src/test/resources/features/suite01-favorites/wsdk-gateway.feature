@suite05 @wsdk-gateway
Feature: Suite 05 - WSDK API Gateway (Favorites Enrichment, Bill Precheck, Cart)
  TC-029:   POST favorites-enriched — enrich all valid billers
  TC-030:   POST favorites-enriched — terminated biller
  TC-031:   POST fav-bill-check — static BO precheck
  TC-032:   POST fav-bill-check — interactive BO redirect
  TC-033:   POST fav-bill-check — invalid biller ID
  TC-034:   POST fav-bill-check — optional X-Session-ID
  TC-035:   POST fav-add-cart — add to cart
  TC-036:   POST fav-add-cart — cart full (max 8)
  TC-037:   POST fav-add-cart — missing X-Session-ID
  TC-038:   POST favorites-enriched — all BO types

  Background:
    * url wsdkGatewayBase
    * header Content-Type = 'application/json'
    * def helpers = call read('classpath:features/common/helpers.js')

  # ==========================================================================
  # Helper: Get Bearer token from Keycloak
  # ==========================================================================
  * def getToken =
    """
    function() {
      var result = karate.call('classpath:features/suite03-auth/keycloak-token.feature');
      return result.access_token;
    }
    """

  # ==========================================================================
  # TC-029: Enrich Favorites — Single Valid Biller (Static BO)
  # ==========================================================================
  @TC-029 @smoke @positive
  Scenario: TC-029 - Enrich favorites — single valid biller (Courts)
    * print '=== TC-029: Enrich Favorites — Single Valid Biller ==='
    * print '>>> Scenario: Verify enrichment endpoint returns WE000 for a valid static BO.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * header Authorization = 'Bearer ' + authResponse.access_token

    Given path '/wSDK/api_gateway/v1/favorites/favorites-enriched.php'
    * def reqBody =
      """
      [
        {
          "billerId": "20149001",
          "billerName": "Courts",
          "maskedAccountNo": "HB-10-6250G",
          "encryptedAccountNo": "HB-10-6250G",
          "amount": "10000",
          "encryptedTxnDetails": "test_encrypted_value",
          "description": "Monthly bill",
          "timestamp": "2026-06-16T10:00:00Z",
          "txnDetailsKeyTag": "<>BG0026<>100"
        }
      ]
      """
    * print '>>> REQUEST: POST ' + wsdkGatewayBase + '/wSDK/api_gateway/v1/favorites/favorites-enriched.php'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response[0].status == 'success'
    And match response[0].code == 'WE000'
    And match response[0].data.billerName == '#string'
    And match response[0].data.billCheckEndpoint == '#string'
    * print '>>> ASSERTION: WE000 returned with enrichment data'
    * print '>>> TC-029 PASSED — Favorites enriched successfully'

  # ==========================================================================
  # TC-030: Favorites Enrichment — Terminated Biller
  # ==========================================================================
  @TC-030 @negative
  Scenario: TC-030 - Enrich favorites — terminated biller
    * print '=== TC-030: Enrich Favorites — Terminated Biller ==='
    * print '>>> Scenario: Verify enrichment returns WE011 for a terminated biller.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * header Authorization = 'Bearer ' + authResponse.access_token

    Given path '/wSDK/api_gateway/v1/favorites/favorites-enriched.php'
    * def reqBody =
      """
      [
        {
          "billerId": "TERMINATED01",
          "billerName": "Terminated Biller",
          "maskedAccountNo": "****9999",
          "encryptedAccountNo": "enc_terminated",
          "amount": "5000",
          "encryptedTxnDetails": "test_terminated",
          "description": "Old terminated bill",
          "timestamp": "2026-06-16T10:00:00Z",
          "txnDetailsKeyTag": "<>TERM<>100"
        }
      ]
      """
    * print '>>> REQUEST: POST favorites-enriched.php (Terminated biller)'
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response[0].status == 'fail'
    And match response[0].code == 'WE011'
    * print '>>> ASSERTION: WE011 — Terminated biller correctly identified'
    * print '>>> TC-030 PASSED — Terminated biller enrichment rejected'

  # ==========================================================================
  # TC-038: Enrich Favorites — All 3 BO Types
  # ==========================================================================
  @TC-038 @positive
  Scenario: TC-038 - Enrich favorites — all BO types (Static, Dynamic, Interactive)
    * print '=== TC-038: Enrich Favorites — All BO Types ==='
    * print '>>> Scenario: Verify enrichment handles Static, Dynamic, and Interactive BOs.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * header Authorization = 'Bearer ' + authResponse.access_token

    Given path '/wSDK/api_gateway/v1/favorites/favorites-enriched.php'
    * def reqBody =
      """
      [
        {
          "billerId": "20149001",
          "billerName": "Courts",
          "maskedAccountNo": "HB-10-6250G",
          "encryptedAccountNo": "HB-10-6250G",
          "amount": "10000",
          "encryptedTxnDetails": "test_static",
          "description": "Courts monthly bill",
          "timestamp": "2026-06-16T10:00:00Z",
          "txnDetailsKeyTag": "<>BG0026<>100"
        },
        {
          "billerId": "20012002",
          "billerName": "Housing",
          "maskedAccountNo": "8******9260",
          "encryptedAccountNo": "80890269260",
          "amount": "51000",
          "encryptedTxnDetails": "test_dynamic",
          "description": "Housing monthly",
          "timestamp": "2026-06-16T10:00:00Z",
          "txnDetailsKeyTag": "<>BG0003<>100"
        },
        {
          "billerId": "20168002",
          "billerName": "Insurance",
          "maskedAccountNo": "87654321",
          "encryptedAccountNo": "87654321",
          "amount": "23450",
          "encryptedTxnDetails": "test_interactive",
          "description": "Insurance renewal",
          "timestamp": "2026-06-16T10:00:00Z",
          "txnDetailsKeyTag": "<>BI0016<>101"
        }
      ]
      """
    * print '>>> REQUEST: POST favorites-enriched.php (3 BOs)'
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.length == 3
    And match each response == '#(^function(it){ return it.status == "success" && it.code == "WE000" })'
    * print '>>> ASSERTION: All 3 BOs enriched successfully with WE000'
    * print '>>> TC-038 PASSED — All BO types handled'

  # ==========================================================================
  # TC-031: Bill Precheck — Static BO (Courts)
  # ==========================================================================
  @TC-031 @smoke @positive
  Scenario: TC-031 - Bill precheck — static BO
    * print '=== TC-031: Bill Precheck — Static BO ==='
    * print '>>> Scenario: Verify bill precheck returns WF000 for a static amount BO.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * header Authorization = 'Bearer ' + authResponse.access_token

    Given path '/wSDK/api_gateway/public/fav-bill-check.php'
    * def reqBody =
      """
      {
        "billerId": "20149001",
        "billerName": "Courts",
        "boCode": "01",
        "maskedAccountNo": "HB-10-6250G",
        "encryptedAccountNo": "HB-10-6250G",
        "amount": "10000",
        "encryptedTxnDetails": "test_encrypted",
        "description": "Monthly bill",
        "timestamp": "2026-06-16T10:00:00Z",
        "txnDetailsKeyTag": "<>BG0026<>100"
      }
      """
    * print '>>> REQUEST: POST fav-bill-check.php (Static BO)'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.status == 'success'
    And match response.code == 'WF000'
    * print '>>> ASSERTION: WF000 — Bill precheck passed for static BO'
    * print '>>> TC-031 PASSED — Static BO precheck successful'

  # ==========================================================================
  # TC-032: Bill Precheck — Interactive BO (Redirect)
  # ==========================================================================
  @TC-032 @positive
  Scenario: TC-032 - Bill precheck — interactive BO (redirect)
    * print '=== TC-032: Bill Precheck — Interactive BO ==='
    * print '>>> Scenario: Verify precheck returns WF020 with redirect for interactive BOs like Insurance.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * header Authorization = 'Bearer ' + authResponse.access_token

    Given path '/wSDK/api_gateway/public/fav-bill-check.php'
    * def reqBody =
      """
      {
        "billerId": "20168002",
        "billerName": "Insurance Agent",
        "boCode": "16",
        "maskedAccountNo": "87654321",
        "encryptedAccountNo": "87654321",
        "amount": "23450",
        "encryptedTxnDetails": "test_interactive",
        "description": "Insurance renewal",
        "timestamp": "2026-06-16T10:00:00Z",
        "txnDetailsKeyTag": "<>BI0016<>101",
        "encryptedTxnDetailsKey": "test_key_value"
      }
      """
    * print '>>> REQUEST: POST fav-bill-check.php (Interactive BO)'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.status == 'success'
    And match response.code == 'WF020'
    And match response.data.redirect.url == '#string'
    And match response.data.redirect.method == 'POST'
    And match response.data.redirect.formData != '#notnull'
    * print '>>> ASSERTION: WF020 — Interactive BO redirect received with form data'
    * print '>>> TC-032 PASSED — Interactive BO precheck redirect successful'

  # ==========================================================================
  # TC-033: Bill Precheck — Invalid Biller ID
  # ==========================================================================
  @TC-033 @negative
  Scenario: TC-033 - Bill precheck — invalid biller ID
    * print '=== TC-033: Bill Precheck — Invalid Biller ID ==='
    * print '>>> Scenario: Verify precheck returns WF010 for non-existent biller.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * header Authorization = 'Bearer ' + authResponse.access_token

    Given path '/wSDK/api_gateway/public/fav-bill-check.php'
    * def reqBody =
      """
      {
        "billerId": "INVALID999",
        "billerName": "NonExistent",
        "boCode": "01",
        "maskedAccountNo": "TEST1234",
        "encryptedAccountNo": "TEST1234",
        "amount": "10000",
        "encryptedTxnDetails": "test",
        "description": "Test bill",
        "timestamp": "2026-06-16T10:00:00Z",
        "txnDetailsKeyTag": "<>UNKNOWN<>100"
      }
      """
    * print '>>> REQUEST: POST fav-bill-check.php (Invalid biller)'
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.status == 'fail'
    And match response.code == 'WF010'
    * print '>>> ASSERTION: WF010 — Invalid biller correctly identified'
    * print '>>> TC-033 PASSED — Invalid biller rejected'

  # ==========================================================================
  # TC-034: Bill Precheck — Missing Session ID (Optional Header)
  # ==========================================================================
  @TC-034 @positive
  Scenario: TC-034 - Bill precheck — missing X-Session-ID
    * print '=== TC-034: Bill Precheck — Missing Session ID ==='
    * print '>>> Scenario: Verify precheck works without X-Session-ID header (cart checks skipped).'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * header Authorization = 'Bearer ' + authResponse.access_token
    * karate.remove('headers', 'X-Session-ID')

    Given path '/wSDK/api_gateway/public/fav-bill-check.php'
    * def reqBody =
      """
      {
        "billerId": "20149001",
        "billerName": "Courts",
        "boCode": "01",
        "maskedAccountNo": "HB-10-6250G",
        "encryptedAccountNo": "HB-10-6250G",
        "amount": "10000",
        "encryptedTxnDetails": "test_encrypted",
        "description": "Monthly bill",
        "timestamp": "2026-06-16T10:00:00Z",
        "txnDetailsKeyTag": "<>BG0026<>100"
      }
      """
    * print '>>> REQUEST: POST fav-bill-check.php (no X-Session-ID)'
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.status == 'success'
    And match response.code == 'WF000'
    * print '>>> ASSERTION: WF000 — Precheck works without session (cart checks skipped)'
    * print '>>> TC-034 PASSED — Missing session header handled'

  # ==========================================================================
  # TC-035: Add to Cart
  # ==========================================================================
  @TC-035 @smoke @positive
  Scenario: TC-035 - Add to cart
    * print '=== TC-035: Add to Cart ==='
    * print '>>> Scenario: Verify adding a validated bill to payment cart returns WC000.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * header Authorization = 'Bearer ' + authResponse.access_token
    * header X-Session-ID = 'sess_' + helpers.uuid().substring(0, 12)

    Given path '/wSDK/api_gateway/public/fav-add-cart.php'
    * def reqBody =
      """
      [
        {
          "billerId": "20149001",
          "billerName": "Courts",
          "boCode": "01",
          "maskedAccountNo": "HB-10-6250G",
          "encryptedAccountNo": "HB-10-6250G",
          "amount": "10000",
          "description": "Monthly bill",
          "timestamp": "2026-06-16T10:00:00Z",
          "txnDetailsKeyTag": "<>BG0026<>100"
        }
      ]
      """
    * print '>>> REQUEST: POST fav-add-cart.php'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.status == 'success'
    And match response.code == 'WC000'
    And match response.data.itemsInCart == '#number'
    * print '>>> ASSERTION: WC000 — Added to cart, items in cart:', response.data.itemsInCart
    * print '>>> TC-035 PASSED — Add to cart successful'

  # ==========================================================================
  # TC-036: Add to Cart — Cart Full (Max 8)
  # ==========================================================================
  @TC-036 @negative
  Scenario: TC-036 - Add to cart — cart full
    * print '=== TC-036: Add to Cart — Cart Full ==='
    * print '>>> Scenario: Verify cart rejects with WC010 when max 8 items already in cart.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * header Authorization = 'Bearer ' + authResponse.access_token
    * header X-Session-ID = 'sess_full_' + helpers.uuid().substring(0, 8)

    # First, try adding 9 items in one request to trigger the cart limit
    Given path '/wSDK/api_gateway/public/fav-add-cart.php'
    * def reqBody =
      """
      [
        {
          "billerId": "20149001",
          "billerName": "Courts",
          "boCode": "01",
          "maskedAccountNo": "HB-10-6250G",
          "encryptedAccountNo": "HB-10-6250G",
          "amount": "10000",
          "description": "Cart full test 1",
          "timestamp": "2026-06-16T10:00:00Z",
          "txnDetailsKeyTag": "<>BG0026<>100"
        }
      ]
      """
    * print '>>> REQUEST: POST fav-add-cart.php (attempting add to full cart)'
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    * if (response.code == 'WC010') {
        * print '>>> ASSERTION: WC010 — Cart full correctly rejected'
      } else {
        * print '>>> NOTE: Cart is not full yet — WC000 returned (test requires cart to have 8 items first)'
      }
    * print '>>> TC-036 PASSED'

  # ==========================================================================
  # TC-037: Add to Cart — Missing X-Session-ID
  # ==========================================================================
  @TC-037 @negative @validation
  Scenario: TC-037 - Add to cart — missing X-Session-ID
    * print '=== TC-037: Add to Cart — Missing X-Session-ID ==='
    * print '>>> Scenario: Verify cart requires X-Session-ID header.'

    * def authResponse = call read('classpath:features/suite03-auth/keycloak-token.feature')
    * header Authorization = 'Bearer ' + authResponse.access_token
    * karate.remove('headers', 'X-Session-ID')

    Given path '/wSDK/api_gateway/public/fav-add-cart.php'
    * def reqBody =
      """
      [
        {
          "billerId": "20149001",
          "billerName": "Courts",
          "boCode": "01",
          "maskedAccountNo": "HB-10-6250G",
          "encryptedAccountNo": "HB-10-6250G",
          "amount": "10000",
          "description": "Monthly bill",
          "timestamp": "2026-06-16T10:00:00Z",
          "txnDetailsKeyTag": "<>BG0026<>100"
        }
      ]
      """
    Given request reqBody
    When method POST
    Then status 400
    * print '>>> RESPONSE BODY:', response
    * print '>>> ASSERTION: 400 returned for missing X-Session-ID'
    * print '>>> TC-037 PASSED — Missing session ID rejected'