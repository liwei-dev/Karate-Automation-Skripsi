# DBLP API Integration Tests for LiweiScholar

This directory contains comprehensive test suites for the DBLP (Database Systems and Logic Programming) APIs used by the LiweiScholar academic search platform.

## Overview

LiweiScholar integrates with three DBLP APIs to provide academic search functionality:
- **Publication API** (`/search/publ/api`) - Search academic publications
- **Author API** (`/search/author/api`) - Search academic authors  
- **Venue API** (`/search/venue/api`) - Search publication venues (conferences/journals)

## Test Files

### Core API Tests
- **`dblp-publication-api.feature`** - Tests for DBLP publication search API
  - Valid search queries with various parameters
  - Author-specific, year-based, and venue-based filtering
  - Error handling and edge cases
  - Response structure validation
  - Performance and consistency testing

- **`dblp-author-api.feature`** - Tests for DBLP author search API
  - Author name searches with affiliations
  - Partial name matching and special characters
  - University and research area filtering
  - Pagination and case sensitivity testing

- **`dblp-venue-api.feature`** - Tests for DBLP venue search API
  - Conference and journal venue searches
  - Acronym-based searching (ICML, CVPR, etc.)
  - Venue type distinction (conference vs journal)
  - Top-tier venue validation

### Integration Tests
- **`dblp-integration.feature`** - Comprehensive integration tests
  - Multi-mode search simulation (mirroring LiweiScholar workflow)
  - Bookmark data extraction from DBLP responses
  - Cross-API consistency validation
  - Performance benchmarking
  - Error handling scenarios

### Utilities and Helpers
- **`dblp-utilities.feature`** - Common utility functions
  - Response validation functions
  - Bookmark data extraction
  - Multi-API search coordination
  - Performance measurement utilities

- **`dblp-search-helper.feature`** - Standardized search helper
  - Reusable search request patterns
  - Parameter normalization
  - Response validation

- **`DblpTestRunner.java`** - JUnit 5 test runner
  - Organized test execution
  - Individual API test suites
  - Complete integration test suite

## Configuration

The DBLP API configuration is defined in `karate-config.js`:

```javascript
dblpBaseUrl: 'https://dblp.org/search',
dblpEndpoints: {
  publication: '/publ/api',
  author: '/author/api', 
  venue: '/venue/api'
}
```

## Running the Tests

### Run All DBLP Tests
```bash
mvn test -Dtest=DblpTestRunner
```

### Run Individual Test Suites
```bash
# Publication API tests only
mvn test -Dtest=DblpTestRunner#testDblpPublicationApi

# Author API tests only  
mvn test -Dtest=DblpTestRunner#testDblpAuthorApi

# Venue API tests only
mvn test -Dtest=DblpTestRunner#testDblpVenueApi

# Integration tests only
mvn test -Dtest=DblpTestRunner#testDblpIntegration
```

### Run with Tags
```bash
# Run tests tagged with @dblp
mvn test -Dkarate.options="--tags @dblp"
```

## Test Scenarios Coverage

### Publication API Tests
- ✅ Valid publication search with IEEE papers
- ✅ Author-specific publication filtering
- ✅ Year-based publication filtering
- ✅ Conference venue filtering
- ✅ DOI validation
- ✅ Empty query handling
- ✅ Invalid parameter error handling
- ✅ Pagination support
- ✅ Special character handling
- ✅ Response structure validation
- ✅ Rate limiting tests
- ✅ Search result consistency

### Author API Tests
- ✅ Well-known author searches
- ✅ Author with affiliation filtering
- ✅ Partial name matching
- ✅ University affiliation searches
- ✅ Multiple author searches
- ✅ Research area filtering
- ✅ Empty query handling
- ✅ Pagination testing
- ✅ Case insensitive searches
- ✅ Special character support
- ✅ Response time validation

### Venue API Tests
- ✅ Major conference searches (ICML, NIPS, etc.)
- ✅ IEEE/ACM conference filtering
- ✅ Journal vs conference distinction
- ✅ Workshop venue searches
- ✅ Acronym-based searches
- ✅ Research area venue filtering
- ✅ Year-based venue searches
- ✅ Pagination support
- ✅ Case sensitivity testing
- ✅ Top-tier venue validation

### Integration Tests
- ✅ LiweiScholar search workflow simulation
- ✅ Multi-mode search coordination
- ✅ Bookmark integration testing
- ✅ Error handling scenarios
- ✅ Performance benchmarking
- ✅ Cross-API consistency validation
- ✅ Advanced search simulation
- ✅ Response caching validation

## API Response Structures

### Publication Response
```json
{
  "result": {
    "query": "machine learning",
    "hits": {
      "total": 12345,
      "computed": 12345,
      "sent": 10,
      "first": 0,
      "hit": [
        {
          "info": {
            "title": "Deep Learning",
            "authors": {"author": ["Ian Goodfellow", "Yoshua Bengio"]},
            "venue": "Nature",
            "year": 2016,
            "type": "article",
            "doi": "10.1038/nature14539",
            "url": "https://www.nature.com/articles/nature14539"
          }
        }
      ]
    },
    "time": {"text": "1.23"}
  }
}
```

### Author Response
```json
{
  "result": {
    "hits": {
      "hit": [
        {
          "info": {
            "author": "Geoffrey E. Hinton",
            "url": "https://dblp.org/pid/h/GeoffreyEHinton",
            "notes": {"note": {"text": "University of Toronto"}}
          }
        }
      ]
    }
  }
}
```

### Venue Response
```json
{
  "result": {
    "hits": {
      "hit": [
        {
          "info": {
            "venue": "International Conference on Machine Learning",
            "acronym": "ICML",
            "type": "conf",
            "url": "https://dblp.org/db/conf/icml/"
          }
        }
      ]
    }
  }
}
```

## Integration with LiweiScholar

These tests validate the exact integration patterns used by LiweiScholar:

1. **Search Mode Switching**: Tests simulate how `main-search.js` switches between publication, author, and venue search modes
2. **Response Processing**: Validates the data structure expected by the frontend
3. **Bookmark Creation**: Tests the extraction of bookmark data from DBLP responses
4. **Error Handling**: Ensures graceful handling of API errors and edge cases
5. **Performance**: Validates response times suitable for interactive search

## Notes

- **Rate Limiting**: DBLP APIs have rate limiting; tests include appropriate delays
- **Response Time**: Tests validate responses complete within 10 seconds
- **Data Consistency**: Tests verify consistent results for repeated queries
- **Error Handling**: Comprehensive testing of malformed queries and edge cases
- **External Dependency**: Tests require internet connectivity to reach DBLP APIs

## Contributing

When adding new DBLP tests:
1. Follow the existing naming pattern: `dblp-{api-type}-{feature}.feature`
2. Include both positive and negative test cases
3. Validate response structure and performance
4. Add integration scenarios that mirror LiweiScholar usage
5. Update this README with new test scenarios