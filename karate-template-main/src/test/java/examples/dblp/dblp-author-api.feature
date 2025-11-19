@dblp
Feature: DBLP Author API Integration Tests
  Testing DBLP author search API for academic author queries used by LiweiScholar

  Background:
    * url dblpBaseUrl + dblpEndpoints.author
    * configure readTimeout = 10000
    
  Scenario: Search for well-known computer science authors
    Given param q = 'Geoffrey Hinton'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
  And match response.result.hits.hit != '#[]'
  * def first = response.result.hits.hit ? response.result.hits.hit[0] : null
  * if (first) karate.match(first.info.author, '#present')
    
  Scenario: Author search with affiliation
    Given param q = 'author:Andrew_Ng machine learning'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
  * def authors = response.result.hits.hit
  * if (authors && authors.length > 0) karate.match(authors[0].info.author, '#present')
    
  Scenario: Search author by partial name
    Given param q = 'Smith computer science'
    And param format = 'json'
    And param h = 20
    When method get
    Then status 200
  And match response.result.hits.hit != '#[]'
    
  Scenario: Author search with university affiliation
    Given param q = 'MIT artificial intelligence'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def authors = response.result.hits.hit
    * match authors != '#[]'
    
  Scenario: Author response structure validation
    Given param q = 'Yann LeCun'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    And match response.result contains { query: '#string', hits: '#present', time: '#present' }
    
  Scenario: Author with complete profile information
    Given param q = 'Turing Award recipient'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    * def first = response.result.hits.hit ? response.result.hits.hit[0] : null
    * if (first) karate.match(first.info.author, '#string')
    
  Scenario: Author search with special characters in name
    Given param q = 'François Chollet'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    
  Scenario: Multiple author search
    Given param q = 'machine learning researchers'
    And param format = 'json'
    And param h = 50
    When method get
    Then status 200
  * def authors = response.result.hits.hit
  * match authors != '#[]'
    
  Scenario: Author search by research area
    Given param q = 'natural language processing'
    And param format = 'json'
    And param h = 15
    When method get
    Then status 200
    * def authors = response.result.hits.hit
    * match authors != '#[]'
    
  Scenario: Empty author query handling
    Given param q = ''
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.total == 0
    
  Scenario: Invalid format parameter for author search
    Given param q = 'computer vision researcher'
  And param format = 'invalid'
    And param h = 10
    When method get
  Then status 200
    
  Scenario: Author pagination test
    Given param q = 'neural network'
    And param format = 'json'
    And param h = 20
    And param f = 0
    When method get
    Then status 200
    * def firstPage = response.result.hits.hit
    
    # Get second page
    Given param q = 'neural network'
    And param format = 'json'
    And param h = 20
    And param f = 20
    When method get
    Then status 200
    * def secondPage = response.result.hits.hit
    
    # Pages should be different
    * match firstPage[0].info.author != secondPage[0].info.author
    
  Scenario: Author search with exact name matching
    Given param q = '"Geoffrey E. Hinton"'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    * def authors = response.result.hits.hit
    * match authors[0].info.author contains 'Geoffrey'
    * match authors[0].info.author contains 'Hinton'
    
  Scenario: Author search response time validation
    Given param q = 'deep learning expert'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * assert responseTime < 5000
    And match response.result.time != '#null'
    
  Scenario: Case insensitive author search
    Given param q = 'yoshua bengio'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def lowerCaseResult = response.result.hits.hit
    
    Given param q = 'YOSHUA BENGIO'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def upperCaseResult = response.result.hits.hit
    
    # Should return similar results
    * match lowerCaseResult[0].info.author == upperCaseResult[0].info.author