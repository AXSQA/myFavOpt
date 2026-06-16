@suite03 @auth
Feature: Suite 03 - Keycloak Token Acquisition
  TC-024:   Acquire access token via client_credentials
  TC-025:   Invalid client credentials — 401

  Background:
    * url keycloakTokenUrl
    * header Content-Type = 'application/x-www-form-urlencoded'

  # ==========================================================================
  # TC-024: Acquire Access Token (called by other features as a reusable call)
  # ==========================================================================
  @TC-024 @smoke @positive
  Scenario: TC-024 - Acquire valid access token
    * print '=== TC-024: Acquire Access Token ==='
    * print '>>> Scenario: Verify Keycloak issues a valid Bearer JWT via client_credentials grant.'

    * print '>>> REQUEST: POST ' + keycloakTokenUrl + ' | grant_type=client_credentials'
    * form grant_type = 'client_credentials'
    * form client_id = keycloakClientId
    * form client_secret = keycloakClientSecret
    When method POST
    Then status 200
    * print '>>> RESPONSE (token hidden): expires_in =', response.expires_in

    And match response.access_token == '#string'
    And match response.expires_in == 300
    And match response.token_type == 'Bearer'
    And match response.scope == 'profile email'
    * print '>>> ASSERTION: Valid JWT access token issued'
    * print '>>> ASSERTION: expires_in = 300 seconds (5 minutes)'
    * print '>>> TC-024 PASSED — Access token acquired'

  # ==========================================================================
  # TC-025: Invalid Client Credentials — 401
  # ==========================================================================
  @TC-025 @negative
  Scenario: TC-025 - Invalid client secret
    * print '=== TC-025: Invalid Client Credentials ==='
    * print '>>> Scenario: Verify Keycloak rejects requests with invalid client_secret.'

    * print '>>> REQUEST: POST ' + keycloakTokenUrl + ' | WRONG client_secret'
    * form grant_type = 'client_credentials'
    * form client_id = keycloakClientId
    * form client_secret = 'this-is-a-wrong-secret'
    When method POST
    Then status 401
    * print '>>> RESPONSE:', response
    * print '>>> ASSERTION: 401 Unauthorized for invalid credentials'
    * print '>>> TC-025 PASSED — Invalid secret correctly rejected'