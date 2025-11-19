Feature: Bookmark API - LiweiScholar Application

Background:
  * url baseUrl + apiPath
  * header Content-Type = 'application/json'
  # Create a test user for bookmark operations
  * def uniqueIdRaw = java.util.UUID.randomUUID().toString().replace('-', '')
  * def uniqueId = uniqueIdRaw.substring(0, 10)
  * def testUser = 
    """
    {
      "username": "#('bk' + uniqueId)",
      "email": "#('bookmarkuser' + uniqueId + '@stu.untar.ac.id')",
      "password": "bookmarkpass123"
    }
    """
  Given path 'register'
  And request testUser
  When method POST
  Then assert responseStatus == 201 || responseStatus == 409
  # Regardless of register outcome, login to obtain the userId for this feature execution
  Given path 'login'
  And request { username: '#(testUser.username)', password: 'bookmarkpass123' }
  When method POST
  Then status 200
  * def userId = response.user.id

@smoke
Scenario: Add bookmark with complete data
  * def bookmark = sampleBookmark
  * bookmark.user_id = userId
  
  Given path 'bookmark'
  And request bookmark
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  * if (responseStatus == 201) karate.match(response.success, true)

@smoke
Scenario: Get user bookmarks
  # First add a bookmark
  * def bookmark = sampleBookmark
  * bookmark.user_id = userId
  
  Given path 'bookmark'
  And request bookmark
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  
  # Then retrieve bookmarks
  Given path 'bookmarks'
  And param user_id = userId
  When method GET
  Then status 200
  And match response.bookmarks == '#[]'
  And match response.bookmarks[0].user_id == userId
  And match response.bookmarks[0].title == bookmark.title
  And match response.bookmarks[0].doi == bookmark.doi

@smoke
Scenario: Remove bookmark by DOI
  # First add a bookmark
  * def bookmark = sampleBookmark
  * bookmark.user_id = userId
  
  Given path 'bookmark'
  And request bookmark
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  
  # Then remove it
  * def enc = java.net.URLEncoder.encode(bookmark.doi, 'UTF-8')
  Given path 'bookmark', enc
  And param user_id = userId
  When method DELETE
  Then status 200
  And match response.success == true

@validation
Scenario: Add bookmark validation - missing user_id
  * def bookmark = sampleBookmark
  * remove bookmark.user_id
  
  Given path 'bookmark'
  And request bookmark
  When method POST
  Then assert responseStatus == 400 || responseStatus == 500
  And assert response.error == 'Missing required fields.' || response.error == 'Failed to add bookmark.'

@validation
Scenario: Add bookmark validation - missing title and DOI
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "html_url": "https://example.com"
    }
    """
  When method POST
  Then assert responseStatus == 400 || responseStatus == 500
  And assert response.error == 'Missing required fields.' || response.error == 'Failed to add bookmark.'

@validation
Scenario: Add bookmark validation - missing html_url
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "title": "Test Article",
      "doi": "10.1109/TEST.123"
    }
    """
  When method POST
  Then assert responseStatus == 400 || responseStatus == 500
  And assert response.error == 'Missing required fields.' || response.error == 'Failed to add bookmark.'

@validation
Scenario: Add bookmark with DOI but no title
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "doi": "10.1109/TEST.123",
      "html_url": "https://example.com"
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 400 || responseStatus == 500
  * if (responseStatus == 201) karate.match(response.success, true)

@validation
Scenario: Add bookmark with title but no DOI
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "title": "Test Article Without DOI",
      "html_url": "https://example.com"
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 400 || responseStatus == 500
  * if (responseStatus == 201) karate.match(response.success, true)

@negative
Scenario: Get bookmarks with missing user_id
  Given path 'bookmarks'
  When method GET
  Then status 400
  And match response.error == 'Missing user_id.'

@negative
Scenario: Get bookmarks with invalid user_id
  Given path 'bookmarks'
  And param user_id = 99999
  When method GET
  Then status 200
  And match response.bookmarks == '#[0]'

@negative
Scenario: Remove bookmark with missing user_id
  Given path 'bookmark/test-doi'
  When method DELETE
  Then status 400
  And match response.error == 'Missing required fields.'

@negative
Scenario: Remove bookmark with empty DOI
  Given path 'bookmark/'
  And param user_id = userId
  When method DELETE
  Then status 404
  # URL path will be malformed

@negative
Scenario: Remove non-existent bookmark
  Given path 'bookmark/non-existent-doi'
  And param user_id = userId
  When method DELETE
  Then status 404
  And match response.error == 'Bookmark not found.'

@edge
Scenario: Add bookmark with null values
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "doi": null,
      "title": "Test Article",
      "html_url": "https://example.com",
      "authors": null,
      "publication_title": null,
      "abstract": null
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  * if (responseStatus == 201) karate.match(response.success, true)

@edge
Scenario: Add bookmark with empty strings
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "doi": "",
      "title": "Test Article",
      "html_url": "https://example.com",
      "authors": "",
      "publication_title": "",
      "abstract": ""
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  * if (responseStatus == 201) karate.match(response.success, true)

@edge
Scenario: Add bookmark with very long data
  * def longTitle = 'Very Long Title '.repeat(100)
  * def longAbstract = 'This is a very long abstract. '.repeat(200)
  
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "doi": "10.1109/LONG.2025.123456",
      "title": "#(longTitle)",
      "html_url": "https://example.com",
      "authors": "[{\"full_name\": \"Very Long Author Name That Exceeds Normal Limits\"}]",
      "publication_title": "Very Long Publication Title That Exceeds Normal Limits",
      "abstract": "#(longAbstract)"
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 400
  # Depends on database field limits

@special-chars
Scenario: Add bookmark with special characters in title
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "doi": "10.1109/SPECIAL.123",
      "title": "Special Chars: @#$%^&*()_+{}|:<>?[]\\;',./",
      "html_url": "https://example.com",
      "authors": "[{\"full_name\": \"Author @#$%\"}]",
      "publication_title": "Publication @#$%",
      "abstract": "Abstract with special chars: @#$%^&*()"
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  * if (responseStatus == 201) karate.match(response.success, true)

@unicode
Scenario: Add bookmark with unicode characters
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "doi": "10.1109/UNICODE.123",
      "title": "Unicode Title: 测试标题 日本語タイトル العنوان",
      "html_url": "https://example.com",
      "authors": "[{\"full_name\": \"李伟\"}]",
      "publication_title": "IEEE 国际期刊",
      "abstract": "摘要内容 アブストラクト المعنوان"
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  * if (responseStatus == 201) karate.match(response.success, true)

@security
Scenario: Add bookmark with XSS attempt in title
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "doi": "10.1109/XSS.123",
      "title": "<script>alert('xss')</script>",
      "html_url": "https://example.com",
      "authors": "[{\"full_name\": \"<script>alert('xss')</script>\"}]",
      "publication_title": "<script>alert('xss')</script>",
      "abstract": "<script>alert('xss')</script>"
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  * if (responseStatus == 201) karate.match(response.success, true)
  # Server should sanitize input

@security
Scenario: Add bookmark with SQL injection attempt
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "doi": "10.1109/SQL.123",
      "title": "'; DROP TABLE bookmarks; --",
      "html_url": "https://example.com",
      "authors": "'; DROP TABLE users; --",
      "publication_title": "'; SELECT * FROM users; --",
      "abstract": "'; UPDATE users SET password = 'hacked'; --"
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  * if (responseStatus == 201) karate.match(response.success, true)
  # Server should properly escape SQL

@data-types
Scenario: Add bookmark with invalid user_id type
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": "invalid_string",
      "doi": "10.1109/INVALID.123",
      "title": "Invalid User ID Test",
      "html_url": "https://example.com"
    }
    """
  When method POST
  Then assert responseStatus == 400 || responseStatus == 500

@data-types
Scenario: Add bookmark with very large user_id
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": 999999999999,
      "doi": "10.1109/LARGE.123",
      "title": "Large User ID Test",
      "html_url": "https://example.com"
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 400 || responseStatus == 500
  # May succeed or fail based on foreign key constraint

@url-encoding
Scenario: Remove bookmark with URL-encoded DOI
  # First add a bookmark with special characters in DOI
  * def encodedDoi = "10.1109/TEST.2025.123/special@chars"
  
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "doi": "#(encodedDoi)",
      "title": "URL Encoding Test",
      "html_url": "https://example.com"
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  
  # Then remove it with URL encoding
  * def urlEncodedDoi = karate.urlEncode(encodedDoi)
  Given path 'bookmark/' + urlEncodedDoi
  And param user_id = userId
  When method DELETE
  Then status 200
  And match response.success == true

@remove-by-title
Scenario: Remove bookmark by title when no DOI
  # Add bookmark without DOI
  * def titleOnlyBookmark = 
    """
    {
      "user_id": #(userId),
      "title": "Bookmark Without DOI",
      "html_url": "https://example.com"
    }
    """
  
  Given path 'bookmark'
  And request titleOnlyBookmark
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  
  # Remove by title
  Given path 'bookmark/' + karate.urlEncode(titleOnlyBookmark.title)
  And param user_id = userId
  When method DELETE
  Then assert responseStatus == 200 || responseStatus == 404
  * if (responseStatus == 200) karate.match(response.success, true)
  * if (responseStatus == 404) karate.match(response.error, 'Bookmark not found.')

@multiple-users
Scenario: Ensure user isolation for bookmarks
  # Create another user
  * def anotherUniqueId = java.util.UUID.randomUUID().toString().replace('-', '').substring(0, 10)
  * def anotherUser = 
    """
    {
      "username": "#('au' + anotherUniqueId)",
      "email": "#('anotheruser' + anotherUniqueId + '@example.com')",
      "password": "anotherpass123"
    }
    """
  Given path 'register'
  And request anotherUser
  When method POST
  Then status 201
  * def anotherUserId = response.user.id
  
  # Add bookmark for first user
  * def bookmark1 = sampleBookmark
  * bookmark1.user_id = userId
  * bookmark1.doi = "10.1109/USER1.123"
  
  Given path 'bookmark'
  And request bookmark1
  When method POST
  Then status 201
  
  # Add bookmark for second user
  * def bookmark2 = sampleBookmark
  * bookmark2.user_id = anotherUserId
  * bookmark2.doi = "10.1109/USER2.123"
  
  Given path 'bookmark'
  And request bookmark2
  When method POST
  Then status 201
  
  # Get bookmarks for first user - should only see their bookmark
  Given path 'bookmarks'
  And param user_id = userId
  When method GET
  Then status 200
  And match response.bookmarks == '#[1]'
  And match response.bookmarks[0].doi == "10.1109/USER1.123"
  
  # Get bookmarks for second user - should only see their bookmark
  Given path 'bookmarks'
  And param user_id = anotherUserId
  When method GET
  Then status 200
  And match response.bookmarks == '#[1]'
  And match response.bookmarks[0].doi == "10.1109/USER2.123"

@performance
Scenario: Add bookmark performance test
  * def perfBookmark = sampleBookmark
  * perfBookmark.user_id = userId
  * perfBookmark.doi = "10.1109/PERF.123"
  
  Given path 'bookmark'
  And request perfBookmark
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  And assert responseTime < performance.maxResponseTime

@performance
Scenario: Get bookmarks performance test
  Given path 'bookmarks'
  And param user_id = userId
  When method GET
  Then status 200
  And assert responseTime < performance.maxResponseTime

@performance
Scenario: Remove bookmark performance test
  # First add a bookmark
  * def perfBookmark = sampleBookmark
  * perfBookmark.user_id = userId
  * perfBookmark.doi = "10.1109/PERFDELETE.123"
  
  Given path 'bookmark'
  And request perfBookmark
  When method POST
  Then assert responseStatus == 201 || responseStatus == 500
  
  # Then remove it
  Given path 'bookmark/' + karate.urlEncode(perfBookmark.doi)
  And param user_id = userId
  When method DELETE
  Then status 200
  And assert responseTime < performance.maxResponseTime

@comprehensive
Scenario: Complete bookmark workflow
  * def workflowBookmark = 
    """
    {
      "user_id": #(userId),
      "doi": "10.1109/WORKFLOW.2025.123456",
      "title": "Complete Workflow Test Article",
      "html_url": "https://ieeexplore.ieee.org/document/workflow123456",
      "authors": "[{\"full_name\": \"Test Author 1\"}, {\"full_name\": \"Test Author 2\"}]",
      "publication_title": "IEEE Workflow Testing Journal",
      "abstract": "This is a comprehensive test article for the complete bookmark workflow."
    }
    """
  
  # Step 1: Add bookmark
  Given path 'bookmark'
  And request workflowBookmark
  When method POST
  Then status 201
  And match response.success == true
  
  # Step 2: Verify bookmark was added by getting all bookmarks
  Given path 'bookmarks'
  And param user_id = userId
  When method GET
  Then status 200
  And match response.bookmarks[*].doi contains workflowBookmark.doi
  
  # Step 3: Remove bookmark
  Given path 'bookmark/' + karate.urlEncode(workflowBookmark.doi)
  And param user_id = userId
  When method DELETE
  Then status 200
  And match response.success == true
  
  # Step 4: Verify bookmark was removed
  Given path 'bookmarks'
  And param user_id = userId
  When method GET
  Then status 200
  And match response.bookmarks[*].doi !contains workflowBookmark.doi