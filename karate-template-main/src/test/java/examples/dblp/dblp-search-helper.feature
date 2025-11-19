Feature: DBLP Search Helper
  Helper feature for making standardized DBLP API requests

  Background:
    * configure readTimeout = 10000

  Scenario: Perform DBLP search
    * url karate.get('url', dblpBaseUrl + dblpEndpoints.publication)
    * def query = karate.get('query', 'machine learning')
    * def maxResults = karate.get('maxResults', 10)
    * def startFrom = karate.get('startFrom', 0)
    
    Given param q = query
    And param format = 'json'
    And param h = maxResults
    And param f = startFrom
    When method get
    Then status 200
    * def searchResponse = response
    
  Scenario: Perform DBLP search with validation
    * call read('classpath:examples/dblp/dblp-search-helper.feature@Perform DBLP search')
    * def isValid = call validateDblpResponse searchResponse
    * match isValid == true