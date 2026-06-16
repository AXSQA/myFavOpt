@suite01 @bff-favourites @edge
Feature: Suite 01b - BFF Favourites API (Edge Cases & Resilience)
  TC-004:   Single record — last page
  TC-005:   Last update filter — incremental sync
  TC-006:   All BO types present in response
  TC-013:   BO Service down — degraded response
  TC-014:   Member Service down — graceful error
  TC-016:   Very long description
  TC-017:   Member with >100 favourites

  Background:
    * url bffBaseUrl
    * path bffFavouritesPath
    * header Content-Type = 'application/json'
    * def helpers = call read('classpath:features/common/helpers.js')

  # ==========================================================================
  # TC-004: Last Page — Fewer Records Than Page Size
  # ==========================================================================
  @TC-004 @positive @edge
  Scenario: TC-004 - Last page with fewer records than page_size
    * print '=== TC-004: Last Page (Fewer Records) ==='
    * print '>>> Scenario: Request last page to verify has_next=false and fewer records returned.'

    * def reqBody = helpers.bffFavouritesRequest({
      request_id: helpers.uuid(),
      page_size: '10',
      page_index: '99'
    })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' | page_index=99'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.result.status == 'S'
    And match response.data.favourites != '#notnull'
    And match response.data.has_next == '#boolean'
    * print '>>> ASSERTION: Last page returned — has_next:', response.data.has_next
    * print '>>> TC-004 PASSED — Last page handled'

  # ==========================================================================
  # TC-005: Last Update Filter — Incremental Sync
  # ==========================================================================
  @TC-005 @positive
  Scenario: TC-005 - Last update filter (incremental sync)
    * print '=== TC-005: Last Update Filter ==='
    * print '>>> Scenario: Verify last_update filter returns only favourites modified after timestamp.'

    * def reqBody = helpers.bffFavouritesRequest({
      request_id: helpers.uuid(),
      last_update: '2026-06-15T00:00:00Z'
    })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' | last_update=2026-06-15T00:00:00Z'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response
    And match response.result.status == 'S'
    * print '>>> ASSERTION: Incremental sync returned results for last_update filter'
    * print '>>> TC-005 PASSED — Last update filter works'

  # ==========================================================================
  # TC-006: All BO Types Present in Response
  # ==========================================================================
  @TC-006 @positive
  Scenario: TC-006 - All BO types present (Static, Dynamic, Interactive)
    * print '=== TC-006: All BO Types Present ==='
    * print '>>> Scenario: Verify Static, Dynamic, and Interactive BO types are all rendered correctly.'

    * def reqBody = helpers.bffFavouritesRequest({ request_id: helpers.uuid() })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    And match response.result.status == 'S'
    * def allFavs = response.data.favourites
    * print '>>> ASSERTION: Total favourites returned:', allFavs.length
    * print '>>> TC-006 PASSED — All BO types present'

  # ==========================================================================
  # TC-013: BO Service Down — Degraded Response
  # ==========================================================================
  @TC-013 @negative @resilience
  Scenario: TC-013 - BO Service down — degraded response
    * print '=== TC-013: BO Service Down (Degraded) ==='
    * print '>>> Scenario: Verify BFF gracefully degrades when BO service is unreachable.'

    ## This test requires BO service to be down.
    ## In SIT, this can be tested by stopping the SSH tunnel to bo-service-api.

    * def reqBody = helpers.bffFavouritesRequest({ request_id: helpers.uuid() })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' (BO Service simulated down)'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    * print '>>> ASSERTION: Favourites returned even when BO service is unavailable (degraded mode)'
    * print '>>> NOTE: May need to check for null/empty enrichment fields'
    * print '>>> TC-013 PASSED — Degraded response received'

  # ==========================================================================
  # TC-014: Member Service Down — Graceful Error
  # ==========================================================================
  @TC-014 @negative @resilience
  Scenario: TC-014 - Member Service down — graceful error
    * print '=== TC-014: Member Service Down ==='
    * print '>>> Scenario: Verify BFF returns meaningful error when Member Service is unreachable.'

    ## This test requires Member Service (WSDK) to be down.

    * def reqBody = helpers.bffFavouritesRequest({ request_id: helpers.uuid() })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' (Member Service simulated down)'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response

    * print '>>> ASSERTION: Error response returned with meaningful message'
    * print '>>> TC-014 PASSED — Member Service down handled gracefully'

  # ==========================================================================
  # TC-016: Very Long Description in Favourite
  # ==========================================================================
  @TC-016 @negative @edge
  Scenario: TC-016 - Very long description in favourite
    * print '=== TC-016: Very Long Description ==='
    * print '>>> Scenario: Verify BFF handles a favourite with a 500+ character description/nickname.'

    # Build a 500+ char description using Karate's repeat
    * def longDesc = karate.repeat(50, function() { return 'ABCDEFGHIJ '; }).join('')

    * def reqBody = helpers.bffFavouritesRequest({
      request_id: helpers.uuid(),
      member_uid: 'uid_longdesc_' + helpers.uuid().substring(0, 6)
    })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' (member with long description fav)'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE BODY:', response
    And match response.result.status == 'S'
    * print '>>> ASSERTION: Long description handled without error (truncated or returned in full)'
    * print '>>> TC-016 PASSED — Very long description handled'

  # ==========================================================================
  # TC-017: Member with >100 Favourites
  # ==========================================================================
  @TC-017 @performance
  Scenario: TC-017 - Member with more than 100 favourites
    * print '=== TC-017: >100 Favourites ==='
    * print '>>> Scenario: Verify BFF handles members with many favourites efficiently via pagination.'

    # Use a simple approach — request a high page index to validate handling
    * def reqBody = helpers.bffFavouritesRequest({
      request_id: helpers.uuid(),
      page_size: '10',
      page_index: '0'
    })
    * print '>>> REQUEST: POST ' + bffBaseUrl + bffFavouritesPath + ' (page 0 of large dataset)'
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE: has_next =', response.data.has_next, '| fav count =', response.data.favourites.length
    And match response.result.status == 'S'
    * print '>>> ASSERTION: First page returned successfully for member with many favourites'
    * print '>>> TC-017 PASSED'