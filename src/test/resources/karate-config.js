/**
 * karate-config.js — Global configuration for My Favorites Optimization API tests.
 *
 * Loaded automatically before every feature file.
 * All returned properties are available as variables in .feature files.
 *
 * Environment selection (default = sit):
 *   mvn test -Puat              → UAT environment
 *   mvn test -Plocal            → localhost
 *   mvn test -Dkarate.env=sit   → explicit SIT
 *
 * Required for SIT/UAT — SOCKS5h SSH tunnel:
 *   ssh -i aws_sit.pem -L 8877:bo-service-api.sit.pay.axs.com.sg:443 ubuntu@10.112.21.99
 *
 * Optional auth:
 *   mvn test -Dbearer.token=eyJhbG...
 */
function fn() {
  var env = karate.env;
  karate.log('====================================================');
  karate.log('  MY FAVORITES OPTIMIZATION — TEST FRAMEWORK');
  karate.log('  karate.env =', env || '(not set, defaulting to sit)');
  karate.log('====================================================');

  if (!env) {
    env = 'sit';
  }

  // -------------------------------------------------------------------------
  // Java type imports for date utilities
  // -------------------------------------------------------------------------
  var LocalDate = Java.type('java.time.LocalDate');
  var DateTimeFormatter = Java.type('java.time.format.DateTimeFormatter');
  var today = LocalDate.now();
  var ISO = DateTimeFormatter.ISO_LOCAL_DATE;

  // -------------------------------------------------------------------------
  // Base configuration (env-agnostic)
  // -------------------------------------------------------------------------
  var config = {
    env: env,

    // --- Service Account (WSDK) ---
    serviceAccountUid: 'a75dcd4b-6de2-41f9-907e-150aea862431',

    // --- Test Data: BO IDs for each category ---
    // Static BO: Courts (20149001) - simple bill payment
    // Dynamic BO: Season Parking / Town Councils
    // Interactive BO: Insurance / agent-type BOs
    boIds: {
      static:   '20149001',
      dynamic:  '20012002',
      interactive: '20168002'
    },
    boIdsList: '20149001,20257001,20154002,20012002,20168002',

    // --- Biller IDs for CRUD tests ---
    testBillerId:       '20002001',
    testBillerIdDelete: '20008001',

    // --- Test account identifiers ---
    testAccountNo:      '100369426',
    testAccountNoDel:   '88888888',
    testMaskedType:     'account_identification',

    // --- Computed dates (ISO yyyy-MM-dd) ---
    todayDate:        today.format(ISO),
    futureStartDate:  today.plusDays(5).format(ISO),
    futureEndDate:    today.plusDays(365).format(ISO),
    pastDate:         today.minusDays(1).format(ISO),

    // --- Timeouts ---
    connectTimeout: 30000,
    readTimeout:    60000
  };

  // -------------------------------------------------------------------------
  // Environment-specific overrides
  // -------------------------------------------------------------------------
  if (env === 'sit') {
    // BFF Favourites API (frontend-facing — called directly by mobile app/Flutter)
    config.bffBaseUrl = 'https://mstation-bff.svc.sit.pay.axs.com.sg:8443';
    config.bffFavouritesPath = '/v1/bff/favourites';

    // Member Service (via WSDK curling endpoint — called internally by BFF)
    config.wsdkEndpoint = 'https://172.16.177.10/wSDK/v2/api/members_curling_endpoint.php';

    // BO Service (via SSH tunnel — local forward on 8877)
    config.boServiceBaseUrl = 'https://bo-service-api.sit.pay.axs.com.sg';

    // WSDK API Gateway (for enrichment, bill precheck, add-to-cart endpoints)
    config.wsdkGatewayBase = 'https://172.16.177.10';

    // Keycloak token endpoint
    config.keycloakTokenUrl = 'https://kcd-int1.sit.pay.axs.com.sg:8080/realms/axs/protocol/openid-connect/token';
    config.keycloakClientId = 'internal-services';
    config.keycloakClientSecret = '8Kpk2BmV4mIfqvgmHmrhgQ0j8PSKUn3H';

    karate.log('Environment: SIT');
    karate.log('  BFF Favourites :', config.bffBaseUrl + config.bffFavouritesPath);
    karate.log('  WSDK Endpoint  :', config.wsdkEndpoint);
    karate.log('  BO Service     :', config.boServiceBaseUrl);

  } else if (env === 'uat') {
    config.bffBaseUrl = 'https://mstation-bff.svc.uat.pay.axs.com.sg:8443';
    config.bffFavouritesPath = '/v1/bff/favourites';
    config.wsdkEndpoint = 'https://<uat-wsdk>/wSDK/v2/api/members_curling_endpoint.php';
    config.boServiceBaseUrl = 'https://bo-service-api.uat.pay.axs.com.sg';
    config.wsdkGatewayBase = 'https://<uat-wsdk-gateway>';
    config.keycloakTokenUrl = 'https://<uat-keycloak>/realms/axs/protocol/openid-connect/token';
    config.keycloakClientId = 'internal-services';
    config.keycloakClientSecret = '<uat-secret>';

    karate.log('Environment: UAT');

  } else if (env === 'local') {
    config.bffBaseUrl = 'http://localhost:8443';
    config.bffFavouritesPath = '/v1/bff/favourites';
    config.wsdkEndpoint = 'http://localhost:9050/wSDK/v2/api/members_curling_endpoint.php';
    config.boServiceBaseUrl = 'http://localhost:8080';
    config.wsdkGatewayBase = 'http://localhost:8080';
    config.keycloakTokenUrl = 'http://localhost:8081/realms/axs/protocol/openid-connect/token';
    config.keycloakClientId = 'internal-services';
    config.keycloakClientSecret = 'local-secret';

    karate.log('Environment: LOCAL');

  } else {
    karate.log('WARNING: Unknown env "' + env + '", falling back to SIT');
    config.wsdkEndpoint = 'https://172.16.177.10/wSDK/v2/api/members_curling_endpoint.php';
    config.boServiceBaseUrl = 'https://bo-service-api.sit.pay.axs.com.sg';
  }

  // -------------------------------------------------------------------------
  // Global default headers for WSDK calls
  // -------------------------------------------------------------------------
  config.wsdkHeaders = {
    'Content-Type': 'application/json',
    'axs-service-account-uid': config.serviceAccountUid
  };

  // -------------------------------------------------------------------------
  // Optional Bearer token (-Dbearer.token=<token>)
  // -------------------------------------------------------------------------
  var bearerToken = java.lang.System.getProperty('bearer.token') || '';
  if (bearerToken && bearerToken.length > 0) {
    karate.configure('headers', { Authorization: 'Bearer ' + bearerToken });
    karate.log('Auth: Bearer token configured from system property');
  } else {
    karate.log('Auth: No bearer token — will auto-acquire from Keycloak if needed');
  }

  // -------------------------------------------------------------------------
  // SOCKS5h Proxy (for corporate network access behind SSH tunnel)
  // -------------------------------------------------------------------------
  var proxyEnabled = java.lang.System.getProperty('karate.proxy.enabled');
  if (proxyEnabled === null || proxyEnabled === 'true') {
    var proxyHost = java.lang.System.getProperty('karate.proxy.host', '127.0.0.1');
    var proxyPort = java.lang.System.getProperty('karate.proxy.port', '8877');
    if (env === 'sit' || env === 'uat') {
      karate.configure('proxy', { uri: 'socks5h://' + proxyHost + ':' + proxyPort });
      karate.log('Proxy: SOCKS5h → ' + proxyHost + ':' + proxyPort +
                 ' (SSH tunnel — ensure tunnel is running)');
    }
  } else {
    karate.log('Proxy: Disabled via -Dkarate.proxy.enabled=false');
  }

  karate.log('====================================================');
  karate.log('Config loaded → env:', config.env);
  karate.log('Dates → today:', config.todayDate,
             '| futureStart:', config.futureStartDate,
             '| futureEnd:', config.futureEndDate);
  karate.log('====================================================');

  return config;
}