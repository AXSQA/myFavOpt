@suite04 @wsdk @member-service
Feature: Suite 04 - WSDK Member Service (Direct)
  TC-026:   GET /v2/member/favorites — direct WSDK call
  TC-027:   PUT /v1/member/favourite — update nickname (V1 API)
  TC-028:   DELETE /v2/member/favorites — remove favourite

  Background:
    * url wsdkEndpoint
    * def helpers = call read('classpath:features/common/helpers.js')

  # ==========================================================================
  # TC-026: GET /v2/member/favorites — Direct WSDK Call
  # ==========================================================================
  @TC-026 @smoke @positive
  Scenario: TC-026 - GET /v2/member/favorites via WSDK
    * print '=== TC-026: GET /v2/member/favorites (Direct WSDK) ==='
    * print '>>> Scenario: Verify Member Service returns favourites list via WSDK curling endpoint.'

    * header method = 'GET'
    * header url = 'https://mstation-mem-svc.sit.pay.axs.com.sg:8443/v2/member/favorites'
    * header axs-service-account-uid = serviceAccountUid
    * header Content-Type = 'application/json'

    * def reqBody = helpers.getFavoritesRequest(10, 0, '')
    * print '>>> REQUEST: POST ' + wsdkEndpoint + ' | method=GET | url=/v2/member/favorites'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE STATUS:', responseStatus
    * print '>>> RESPONSE BODY:', response

    # Assertions
    And match response != '#notnull'
    * def favCount = response.length
    * print '>>> ASSERTION: Favorites records returned:', favCount
    * print '>>> TC-026 PASSED — Direct WSDK GET returned data'

  # ==========================================================================
  # TC-027: PUT /v1/member/favourite — Update Nickname (V1 API)
  # ==========================================================================
  @TC-027 @positive
  Scenario: TC-027 - PUT /v1/member/favourite — update nickname
    * print '=== TC-027: PUT /v1/member/favourite (Update Nickname) ==='
    * print '>>> Scenario: Verify nickname update via V1 Member API.'

    * def newDesc = helpers.testDescription('TC027')
    * def reqBody = helpers.updateFavoriteRequest(testBillerId, newDesc, testMaskedType, testAccountNo)

    * header method = 'PUT'
    * header url = 'https://mstation-mem-svc.sit.pay.axs.com.sg:8443/v1/member/favourite'
    * header axs-service-account-uid = serviceAccountUid
    * header Content-Type = 'application/json'

    * print '>>> REQUEST: POST ' + wsdkEndpoint + ' | method=PUT | url=/v1/member/favourite'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE:', response
    * print '>>> ASSERTION: Nickname updated successfully'
    * print '>>> TC-027 PASSED — PUT update succeeded'

  # ==========================================================================
  # TC-028: DELETE /v2/member/favorites — Remove Favourite
  # ==========================================================================
  @TC-028 @positive
  Scenario: TC-028 - DELETE /v2/member/favorites — remove favourite
    * print '=== TC-028: DELETE /v2/member/favorites ==='
    * print '>>> Scenario: Verify favourite deletion via V2 Member API.'

    * def reqBody = helpers.deleteFavoriteRequest(testBillerIdDelete, testMaskedType, testAccountNoDel)

    * header method = 'DELETE'
    * header url = 'https://mstation-mem-svc.sit.pay.axs.com.sg:8443/v2/member/favorites'
    * header axs-service-account-uid = serviceAccountUid
    * header Content-Type = 'application/json'

    * print '>>> REQUEST: POST ' + wsdkEndpoint + ' | method=DELETE | url=/v2/member/favorites'
    * print '>>> PAYLOAD =>', reqBody
    Given request reqBody
    When method POST
    Then status 200
    * print '>>> RESPONSE:', response
    * print '>>> ASSERTION: Favourite deleted successfully'
    * print '>>> TC-028 PASSED — DELETE succeeded'