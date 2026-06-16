/**
 * helpers.js — Shared JavaScript utility functions for My Favorites Optimization tests.
 *
 * Usage in a feature file:
 *   * def helpers = call read('classpath:features/common/helpers.js')
 *   * def idKey   = helpers.uuid()
 *   * def future  = helpers.addDays(5)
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
     * Build a GET favorites request body.
     * @param {number} size  - page size (default 10)
     * @param {number} page  - page number (default 0)
     * @param {string} sort  - sort field (default '')
     */
    getFavoritesRequest: function(size, page, sort) {
      return {
        size: (size || 10).toString(),
        page: (page || 0).toString(),
        sort: sort || ''
      };
    },

    /**
     * Build a PUT (update) favorite nickname request body.
     * @param {string} billerId
     * @param {string} description - new nickname
     * @param {string} maskedType
     * @param {string} accountNumber
     */
    updateFavoriteRequest: function(billerId, description, maskedType, accountNumber) {
      return {
        description: description,
        biller_id: billerId,
        masked_type: maskedType || 'account_identification',
        account_number: accountNumber
      };
    },

    /**
     * Build a DELETE favorite request body.
     * @param {string} billerId
     * @param {string} maskedType
     * @param {string} accountNumber
     */
    deleteFavoriteRequest: function(billerId, maskedType, accountNumber) {
      return {
        biller_id: billerId,
        masked_type: maskedType || 'account_identification',
        account_number: accountNumber
      };
    },

    /**
     * Generate a unique test description/nickname for a favorite.
     */
    testDescription: function(prefix) {
      return (prefix || 'fav') + '_krt_' + UUID.randomUUID().toString().substring(0, 8);
    },

    /**
     * Build a BFF Favourites API request body (POST /v1/bff/favourites).
     *
     * @param {object} overrides - optional overrides for any field
     */
    bffFavouritesRequest: function(overrides) {
      var req = {
        request_id: UUID.randomUUID().toString(),
        platform_type: 'IOS',
        device_model: 'iPhone15',
        device_id: 'device_' + UUID.randomUUID().toString().substring(0, 8),
        os_version: '18.0',
        app_version: '7.20.0',
        page_size: '10',
        page_index: '0',
        last_update: '',
        service_account_id: 'sa_' + UUID.randomUUID().toString().substring(0, 8),
        member_email: 'testuser_' + UUID.randomUUID().toString().substring(0, 6) + '@example.com',
        member_uid: 'uid_' + UUID.randomUUID().toString().substring(0, 8)
      };
      // Merge overrides if provided
      if (overrides) {
        for (var key in overrides) {
          if (overrides.hasOwnProperty(key)) {
            req[key] = overrides[key];
          }
        }
      }
      return req;
    },

    /**
     * Build a full BFF favourites URL.
     * @param {string} bffBaseUrl - the BFF base URL from config
     * @param {string} bffPath - the BFF path from config
     */
    bffFavouritesUrl: function(bffBaseUrl, bffPath) {
      return bffBaseUrl + (bffPath || '/v1/bff/favourites');
    }
  };
}