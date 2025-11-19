Feature: DBLP Test Utilities
  Common utilities and helper functions for DBLP API testing

  Background:
    * def validateDblpResponse = 
    """
    function(response) {
      // Validate standard DBLP response structure
      karate.match(response, {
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
      });
      
      return response.result.hits.hit.length > 0;
    }
    """
    
    * def extractBookmarkData =
    """
    function(dblpArticles) {
      var bookmarks = [];
      for (var i = 0; i < dblpArticles.length; i++) {
        var article = dblpArticles[i].info;
        var bookmark = {
          title: article.title,
          authors: article.authors.author || article.authors,
          year: article.year,
          venue: article.venue,
          doi: article.doi || '',
          url: article.url || article.ee || '',
          source: 'DBLP',
          dblpKey: dblpArticles[i]['@key'] || ''
        };
        bookmarks.push(bookmark);
      }
      return bookmarks;
    }
    """
    
    * def searchAllDblpApis =
    """
    function(query, maxResults) {
      maxResults = maxResults || 10;
      var results = {
        query: query,
        publications: [],
        authors: [],
        venues: [],
        timestamp: new Date().toISOString()
      };
      
      // Search publications
      var pubUrl = dblpBaseUrl + dblpEndpoints.publication;
      var pubResponse = karate.call('classpath:examples/dblp/dblp-search-helper.feature', {
        url: pubUrl,
        query: query,
        maxResults: maxResults
      });
      results.publications = pubResponse.response.result.hits.hit || [];
      
      // Search authors  
      var authUrl = dblpBaseUrl + dblpEndpoints.author;
      var authResponse = karate.call('classpath:examples/dblp/dblp-search-helper.feature', {
        url: authUrl,
        query: query,
        maxResults: maxResults
      });
      results.authors = authResponse.response.result.hits.hit || [];
      
      // Search venues
      var venueUrl = dblpBaseUrl + dblpEndpoints.venue;
      var venueResponse = karate.call('classpath:examples/dblp/dblp-search-helper.feature', {
        url: venueUrl,
        query: query,
        maxResults: maxResults
      });
      results.venues = venueResponse.response.result.hits.hit || [];
      
      return results;
    }
    """
    
    * def generateTestQueries =
    """
    function() {
      return {
        simple: ['machine learning', 'computer vision', 'artificial intelligence'],
        complex: ['author:Geoffrey_Hinton deep learning', 'venue:ICML neural networks', 'year:2023 transformers'],
        edge_cases: ['', 'a', 'very long query with many words that might cause issues'],
        special_chars: ['C++', 'François Chollet', 'AI/ML', 'query with "quotes"'],
        academic_terms: ['neural networks', 'natural language processing', 'computer graphics', 'data mining']
      };
    }
    """
    
    * def validateArticleStructure =
    """
    function(article) {
      var required = ['title', 'authors', 'year', 'venue'];
      var optional = ['doi', 'url', 'ee', 'pages', 'type'];
      
      for (var i = 0; i < required.length; i++) {
        if (!article.info[required[i]]) {
          return { valid: false, missing: required[i] };
        }
      }
      
      return { 
        valid: true, 
        hasOptional: optional.filter(function(field) { 
          return article.info[field]; 
        })
      };
    }
    """
    
    * def measureSearchPerformance =
    """
    function(searchFunction, queries) {
      var results = [];
      for (var i = 0; i < queries.length; i++) {
        var startTime = Date.now();
        var response = searchFunction(queries[i]);
        var endTime = Date.now();
        
        results.push({
          query: queries[i],
          responseTime: endTime - startTime,
          resultCount: response.result.hits.total,
          success: response.result.hits.hit.length > 0
        });
      }
      return results;
    }
    """