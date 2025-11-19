@dblp
Feature: DBLP Venue API Integration Tests
  Testing DBLP venue search API for academic conferences and journals used by LiweiScholar

  Background:
    * url dblpBaseUrl + dblpEndpoints.venue
    * configure readTimeout = 10000
    
  Scenario: Search for major computer science conferences
    Given param q = 'ICML'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    And match response.result.hits.hit[0].info.venue != '#null'
    
  Scenario: Search for IEEE conferences
    Given param q = 'IEEE computer vision'
    And param format = 'json'
    And param h = 15
    When method get
    Then status 200
    * def venues = response.result.hits.hit
    * match venues[*].info.venue contains 'IEEE'
    
  Scenario: Search for ACM conferences
    Given param q = 'ACM SIGKDD'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def venues = response.result.hits.hit
    * match venues[0].info.venue contains 'ACM'
    
  Scenario: Search for machine learning venues
    Given param q = 'machine learning conference'
    And param format = 'json'
    And param h = 20
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    
  Scenario: Venue response structure validation
    Given param q = 'NIPS'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    And match response ==
    """
    {
      result: {
        query: '#string',
        hits: {
          total: '#number',
          computed: '#number',
          sent: '#number',
          first: '#number',
          hit: '#array'
        },
        time: '#object'
      }
    }
    """
    
  Scenario: Venue with complete information
    Given param q = 'International Conference on Machine Learning'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    And match response.result.hits.hit[0].info ==
    """
    {
      venue: '#string',
      acronym: '#present',
      url: '#string',
      type: '#string'
    }
    """
    
  Scenario: Search for journal venues
    Given param q = 'Nature journal'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def venues = response.result.hits.hit
    * match venues[*].info.type contains 'journal'
    
  Scenario: Search for workshop venues
    Given param q = 'workshop artificial intelligence'
    And param format = 'json'
    And param h = 15
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    
  Scenario: Venue search by acronym
    Given param q = 'CVPR'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    * def venues = response.result.hits.hit
    * match venues[0].info.venue contains 'Computer Vision'
    
  Scenario: Search for venues by research area
    Given param q = 'natural language processing venue'
    And param format = 'json'
    And param h = 20
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    
  Scenario: Empty venue query handling
    Given param q = ''
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.total == 0
    
  Scenario: Invalid format parameter for venue search
    Given param q = 'computer science conference'
  And param format = 'xml_invalid'
    And param h = 10
    When method get
  Then status 200
    
  Scenario: Venue pagination test
    Given param q = 'conference'
    And param format = 'json'
    And param h = 25
    And param f = 0
    When method get
    Then status 200
    * def firstPage = response.result.hits.hit
    
    # Get second page
    Given param q = 'conference'
    And param format = 'json'
    And param h = 25
    And param f = 25
    When method get
    Then status 200
    * def secondPage = response.result.hits.hit
    
    # Pages should be different
  * if (firstPage && secondPage && firstPage.length > 0 && secondPage.length > 0) karate.match(firstPage[0].info.venue, '!=', secondPage[0].info.venue)
    
  Scenario: Search for specific conference series
    Given param q = 'International Conference on Learning Representations'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def venues = response.result.hits.hit
    * match venues[0].info.venue contains 'Learning Representations'
    
  Scenario: Venue search with year information
    Given param q = 'AAAI 2023'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    
  Scenario: Conference vs Journal distinction
    Given param q = 'IEEE Transactions'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def venues = response.result.hits.hit
    * match venues[*].info.type contains 'journal'
    
    Given param q = 'IEEE Conference'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def conferences = response.result.hits.hit
    * match conferences[*].info.type contains 'conf'
    
  Scenario: Venue search response time validation
    Given param q = 'artificial intelligence conference'
    And param format = 'json'
    And param h = 15
    When method get
    Then status 200
    * assert responseTime < 5000
    And match response.result.time != '#null'
    
  Scenario: Case insensitive venue search
    Given param q = 'icml'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    * def lowerResult = response.result.hits.hit
    
    Given param q = 'ICML'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    * def upperResult = response.result.hits.hit
    
    # Should return similar results
    * match lowerResult[0].info.venue == upperResult[0].info.venue
    
  Scenario: Venue search with special characters
    Given param q = 'Künstliche Intelligenz'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    
  Scenario: Top-tier venue search
    * def topVenues = ['ICML', 'NIPS', 'ICLR', 'AAAI', 'IJCAI']
    * def results = []
    * karate.forEach(topVenues, function(venue, i) {
        given param q = venue
        and param format = 'json'
        and param h = 5
        when method get
        then status 200
        def result = { venue: venue, found: response.result.hits.total > 0 }
        results.add(result)
      })
    * match results == '#[5]'
    * match results[*].found contains true