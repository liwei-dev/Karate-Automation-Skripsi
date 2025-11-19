@dblp
Feature: DBLP API Integration Tests for LiweiScholar
  Testing complete DBLP integration workflow as used by LiweiScholar application

  Background:
    * configure readTimeout = 15000
    
  Scenario: LiweiScholar search workflow - Publication search
    # Test the exact workflow used in main-search.js for publication search
    * url dblpBaseUrl + dblpEndpoints.publication
    Given param q = 'machine learning'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    
    # Validate structure expected by LiweiScholar frontend
    * def articles = response.result.hits.hit
    * match articles[0].info.title != '#null'
    * match articles[0].info.authors != '#null'
    * match articles[0].info.year != '#null'
    * match articles[0].info.venue != '#null'
    
    # Test article details that would be displayed
    * def firstArticle = articles[0].info
    * print 'Title:', firstArticle.title
    * print 'Authors:', firstArticle.authors
    * print 'Year:', firstArticle.year
    * print 'Venue:', firstArticle.venue
    
  Scenario: LiweiScholar search workflow - Author search
    # Test the exact workflow used in main-search.js for author search
    * url dblpBaseUrl + dblpEndpoints.author
    Given param q = 'Geoffrey Hinton'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    
    # Validate author information structure
    * def authors = response.result.hits.hit
    * match authors[0].info.author != '#null'
    * match authors[0].info.url != '#null'
    
  Scenario: LiweiScholar search workflow - Venue search
    # Test the exact workflow used in main-search.js for venue search
    * url dblpBaseUrl + dblpEndpoints.venue
    Given param q = 'ICML'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    And match response.result.hits.hit != '#[]'
    
    # Validate venue information structure
    * def venues = response.result.hits.hit
    * match venues[0].info.venue != '#null'
    * match venues[0].info.type != '#null'
    
  Scenario: Multi-mode search simulation
    # Simulate how LiweiScholar switches between different search modes
    * def searchQuery = 'artificial intelligence'
    * def results = {}
    
    # Search publications
    * url dblpBaseUrl + dblpEndpoints.publication
    Given param q = searchQuery
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    * def publications = response.result.hits.hit
    * set results.publications = publications
    
    # Search authors
    * url dblpBaseUrl + dblpEndpoints.author
    Given param q = searchQuery
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    * def authors = response.result.hits.hit
    * set results.authors = authors
    
    # Search venues
    * url dblpBaseUrl + dblpEndpoints.venue
    Given param q = searchQuery
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    * def venues = response.result.hits.hit
    * set results.venues = venues
    
    # Validate all search types returned results
    * match results.publications != '#[]'
    * match results.authors != '#[]'
    * match results.venues != '#[]'
    
  Scenario: LiweiScholar bookmark integration test
    # Test searching for articles that could be bookmarked
    * url dblpBaseUrl + dblpEndpoints.publication
    Given param q = 'neural networks deep learning'
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    * def articles = response.result.hits.hit
    
    # Simulate extracting bookmark data from DBLP response
    * def bookmarkData = []
    * karate.forEach(articles, function(article, i) {
        def bookmark = {
          title: article.info.title,
          authors: article.info.authors.author ? article.info.authors.author : article.info.authors,
          year: article.info.year,
          venue: article.info.venue,
          doi: article.info.doi || '',
          url: article.info.url || article.info.ee,
          source: 'DBLP'
        }
        bookmarkData.add(bookmark)
      })
    
    # Validate bookmark data structure
    * match bookmarkData == '#[5]'
    * match bookmarkData[0] ==
    """
    {
      title: '#string',
      authors: '#present',
      year: '#number',
      venue: '#string',
      doi: '#string',
      url: '#string',
      source: 'DBLP'
    }
    """
    
  Scenario: Error handling for LiweiScholar integration
    # Test error scenarios that LiweiScholar should handle gracefully
    
    # Test with malformed query
    * url dblpBaseUrl + dblpEndpoints.publication
    Given param q = 'query with @#$%^&* special chars'
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    # DBLP should handle special characters gracefully
    
    # Test with very large result request
    Given param q = 'computer science'
    And param format = 'json'
    And param h = 1000
    When method get
    Then status 200
    # Should be limited by DBLP's max results
    
  Scenario: Performance test for LiweiScholar search
    # Test response times for typical LiweiScholar queries
    * def queries = ['machine learning', 'artificial intelligence', 'computer vision', 'natural language processing']
    * def responseTimes = []
    
    * karate.forEach(queries, function(query, i) {
        url dblpBaseUrl + dblpEndpoints.publication
        given param q = query
        and param format = 'json'
        and param h = 10
        when method get
        then status 200
        responseTimes.add(responseTime)
      })
    
    # All queries should complete within reasonable time
    * karate.forEach(responseTimes, function(time, i) {
        assert time < 10000
      })
    
  Scenario: Cross-API consistency test
    # Test that same query returns related results across all APIs
    * def query = 'machine learning'
    
    # Get publications
    * url dblpBaseUrl + dblpEndpoints.publication
    Given param q = query
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def publications = response.result.hits.hit
    
    # Get authors
    * url dblpBaseUrl + dblpEndpoints.author
    Given param q = query
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def authors = response.result.hits.hit
    
    # Get venues
    * url dblpBaseUrl + dblpEndpoints.venue
    Given param q = query
    And param format = 'json'
    And param h = 10
    When method get
    Then status 200
    * def venues = response.result.hits.hit
    
    # All should return results for such a common query
    * match publications != '#[]'
    * match authors != '#[]'
    * match venues != '#[]'
    
  Scenario: LiweiScholar advanced search simulation
    # Test complex queries that LiweiScholar users might perform
    
    # Search for recent ML papers from top venues
    * url dblpBaseUrl + dblpEndpoints.publication
    Given param q = 'machine learning venue:ICML year:2023'
    And param format = 'json'
    And param h = 15
    When method get
    Then status 200
    * def recentPapers = response.result.hits.hit
    
    # Validate year filtering worked
    * match recentPapers[*].info.year contains 2023
    * match recentPapers[*].info.venue contains 'ICML'
    
  Scenario: API response caching simulation
    # Test that repeated queries return consistent results (for caching)
    * def query = 'deep learning'
    * url dblpBaseUrl + dblpEndpoints.publication
    
    # First request
    Given param q = query
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    * def firstResponse = response.result.hits.hit
    
    # Second request (simulate cache check)
    Given param q = query
    And param format = 'json'
    And param h = 5
    When method get
    Then status 200
    * def secondResponse = response.result.hits.hit
    
    # Results should be identical
    * match firstResponse[0].info.title == secondResponse[0].info.title