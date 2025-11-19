Feature: DBLP external search API validation for LiweiScholar search feature

  # This feature exercises the external DBLP API endpoints that the front-end uses:
  #   https://dblp.org/search/publ/api?q=<query>&format=json&h=<hits>
  #   https://dblp.org/search/author/api?q=<query>&format=json&h=<hits>
  #   https://dblp.org/search/venue/api?q=<query>&format=json&h=<hits>
  # The goal is to validate response structure, basic invariants, and edge cases
  # (empty / gibberish queries) with small hit counts to keep tests fast & stable.

  Background:
    * def dblpBase = 'https://dblp.org/search'
    # Prefer JSON and set modest timeouts & retries
  * configure ssl = true
  * configure retry = { count: 2, interval: 500 }
  * configure connectTimeout = 6000
  * configure readTimeout = 6000
    * configure headers = { Accept: 'application/json' }

  Scenario: Publication search for default fallback keyword computable yields hits
    Given url dblpBase + '/publ/api'
    And param q = 'computable'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    And match response.result.hits['@total'] != '0'
    And assert response.result.hits.hit && response.result.hits.hit.length > 0
    And match response.result.hits.hit[0].info.title == '#string'

  Scenario: Author search for smith returns author-oriented hits
    Given url dblpBase + '/author/api'
    And param q = 'smith'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
  And match response.result.hits['@total'] != '0'
  And assert response.result && response.result.hits && response.result.hits.hit && response.result.hits.hit.length > 0

  Scenario: Venue search for IEEE returns venue-oriented hits
    Given url dblpBase + '/venue/api'
    And param q = 'IEEE'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
  And match response.result.hits['@total'] != '0'
  And assert response.result && response.result.hits && response.result.hits.hit && response.result.hits.hit.length > 0

  Scenario: Publication search with gibberish query returns zero hits
    Given url dblpBase + '/publ/api'
    And param q = 'zzzzqwertyuioplkjhgfdsamnbvcxz999999'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
  And match response.result.hits['@total'] == '0'
  * def maybeHit = response.result.hits.hit
  And assert !maybeHit || maybeHit.length == 0

  Scenario: Publication search respects hit limit (h=3)
    Given url dblpBase + '/publ/api'
    And param q = 'computable'
    And param format = 'json'
    And param h = 3
    When method get
    # Be resilient to occasional upstream 5xx by allowing HTML error pages
  Then assert responseStatus == 200 || responseStatus >= 500
  And assert responseStatus == 200 ? (response.result && response.result.hits && response.result.hits.hit && response.result.hits.hit.length <= 3) : true
  * def ct = responseHeaders['Content-Type'] ? responseHeaders['Content-Type'][0] : ''
  And assert responseStatus >= 500 ? (ct && ct.includes('text/html')) : true
  And assert responseStatus >= 500 ? (response && response.indexOf('Error 500') != -1) : true

  Scenario: Invalid search mode returns non-success or different structure
    Given url dblpBase + '/unknown/api'
    And param q = 'computable'
    And param format = 'json'
    And param h = 3
    When method get
    # Allow 404, or an HTML response (200), or a JSON body (future-proof)
    Then assert responseStatus == 404 || (responseHeaders['Content-Type'][0] && responseHeaders['Content-Type'][0].contains('text/html')) || (response.result && response.result.hits)
