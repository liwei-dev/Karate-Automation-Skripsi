@dblp
Feature: DBLP Publication API Integration Tests
  Testing DBLP publication search API for academic paper queries used by LiweiScholar

  Background:
    * url dblpBaseUrl + dblpEndpoints.publication
    * configure readTimeout = 10000
    
  Scenario: Valid publication search with IEEE papers
    Given param q = 'machine learning'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    And match response.result.hits.hit[0].info != '#null'
    And match response.result.hits.hit[0].info.title != '#null'
    
  Scenario: Search IEEE publications with specific format
    Given param q = 'ieee artificial intelligence'
    And param format = 'json'
    And param h = 5
    And param f = 0
    When method get
    Then status 200
    And match response.result.hits.total == '#number'
    And match response.result.hits.hit[*].info.type contains 'article'
    
  Scenario: Publication search with DOI validation
    Given param q = 'doi:10.1109/TKDE.2020.2986722'
    And param format = 'json'
    And param h = 1
    When method get
    Then status 200
    And match response.result.hits.hit[0].info.doi == '#present'
    
  Scenario: Author-specific publication search
    Given param q = 'author:John_Smith machine learning'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.hit[*].info.authors != '#null'
    
  Scenario: Year-based publication filtering
    Given param q = 'neural networks year:2023'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def publications = response.result.hits.hit
    * match publications[*].info.year contains '2023'
    
  Scenario: Conference publication search
    Given param q = 'venue:ICML deep learning'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    And match response.result.hits.hit[*].info.venue contains 'ICML'
    
  Scenario: Empty query handling
    Given param q = ''
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.total == 0
    
  Scenario: Invalid parameter handling
    Given param q = 'machine learning'
  And param format = 'invalid_format'
    And param h = 10
    When method get
  Then status 200
    
  Scenario: Large result set with pagination
    Given param q = 'computer science'
    And param format = 'json'
    And param h = 100
    And param f = 0
    When method get
    Then status 200
  And match response.result.hits.hit != '#[]'
    
  Scenario: Search with special characters
    Given param q = 'C++ programming'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    
  Scenario: Response structure validation
    Given param q = 'artificial intelligence'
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
    
  Scenario: Publication with complete metadata
    Given param q = 'title:"A Comprehensive Survey of Machine Learning"'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    And match response.result.hits.hit[0].info ==
    """
    {
      title: '#string',
      authors: '#present',
      venue: '#present',
      year: '#number',
      type: '#string',
      url: '#string'
    }
    """
    
  Scenario: API rate limiting test
    * def queries = ['query1', 'query2', 'query3', 'query4', 'query5']
    * def results = []
    * karate.forEach(queries, function(q, i) {
        given param q = q
        and param format = 'json'
        and param h = 1
        when method get
        then status 200
        * def result = { query: q, status: responseStatus, time: responseTime }
        * results.add(result)
      })
    * match results == '#[5]'
    
  Scenario: Search result consistency
    * def query = 'machine learning neural networks'
    Given param q = query
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def firstResult = response.result.hits.hit[0]
    
    # Make same request again
    Given param q = query
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def secondResult = response.result.hits.hit[0]
    
    # Results should be consistent
    * match firstResult.info.key == secondResult.info.key