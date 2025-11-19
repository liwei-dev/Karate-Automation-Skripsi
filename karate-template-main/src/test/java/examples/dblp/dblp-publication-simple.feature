@dblp
Feature: DBLP Publication API - Basic Tests
  Testing DBLP publication search API for academic paper queries used by LiweiScholar

  Background:
    * url dblpBaseUrl + dblpEndpoints.publication
    * configure readTimeout = 10000
    
  Scenario: Simple publication search test
    Given param q = 'machine learning'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    And match response.result.hits.hit[0].info != '#null'
    And match response.result.hits.hit[0].info.title != '#null'
    
  Scenario: IEEE publication search
    Given param q = 'ieee artificial intelligence'
    And param format = 'json'
    And param h = 3
    When method get
    Then status 200
    And match response.result.hits.total == '#number'
    
  Scenario: Empty query test
    Given param q = ''
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.total == 0