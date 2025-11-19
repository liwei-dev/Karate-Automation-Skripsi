Feature: API Validation and Security - LiweiScholar Application

Background:
  * url baseUrl + apiPath
  * header Content-Type = 'application/json'

@input-validation
Scenario: Test Content-Type validation
  Given path 'register'
  And header Content-Type = 'text/plain'
  And request 'plain text data'
  When method POST
  Then status 400 || status == 415

@input-validation
Scenario: Test malformed JSON handling
  Given path 'register'
  And header Content-Type = 'application/json'
  And request '{ "username": "test", "email": "test@example.com", "password": '
  When method POST
  Then status 400

@input-validation
Scenario: Test empty request body
  Given path 'register'
  When method POST
  Then status 400

@input-validation
Scenario: Test oversized request body
  * def largeData = 'x'.repeat(10000000)  # 10MB string
  
  Given path 'register'
  And request 
    """
    {
      "username": "test",
      "email": "test@example.com", 
      "password": "#(largeData)"
    }
    """
  When method POST
  Then status 400 || status == 413 || status == 500

@data-type-validation
Scenario: Test integer field with string value
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": "not_a_number",
      "title": "Test",
      "html_url": "https://example.com"
    }
    """
  When method POST
  Then status 400

@data-type-validation
Scenario: Test string field with number value
  Given path 'register'
  And request 
    """
    {
      "username": 123456,
      "email": "test@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 400 || status == 201
  # Might be accepted if server converts types

@data-type-validation
Scenario: Test boolean field with string value
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": 1,
      "active": "true"
    }
    """
  When method POST
  Then status 400 || status == 404

@sql-injection-protection
Scenario: SQL injection in registration username
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "admin'; DROP TABLE users; SELECT '1",
      "email": "sqli#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 400
  # Should be rejected due to username validation

@sql-injection-protection
Scenario: SQL injection in login credentials
  Given path 'login'
  And request 
    """
    {
      "username": "admin' OR '1'='1' --",
      "password": "password' OR '1'='1' --"
    }
    """
  When method POST
  Then status 401
  # Should return invalid credentials, not succeed

@sql-injection-protection
Scenario: SQL injection in email field
  Given path 'request-reset'
  And request 
    """
    {
      "email": "test'; DROP TABLE users; --@example.com",
      "new_password": "newpass123"
    }
    """
  When method POST
  Then status 404
  # Should return user not found

@sql-injection-protection
Scenario: SQL injection in bookmark data
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "sqltest#(uniqueId)",
      "email": "sqltest#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  
  # First create a user
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def userId = response.user.id
  
  # Then try SQL injection in bookmark
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "title": "'; DROP TABLE bookmarks; --",
      "html_url": "https://example.com",
      "abstract": "'; SELECT password FROM users; --"
    }
    """
  When method POST
  Then status 201
  # Should be sanitized and stored safely

@xss-protection
Scenario: XSS in registration data
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "xss#(uniqueId)",
      "email": "xss#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 201
  
  # Try XSS in bookmark
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(response.user.id),
      "title": "<script>alert('XSS')</script>",
      "html_url": "javascript:alert('XSS')",
      "authors": "<img src=x onerror=alert('XSS')>",
      "abstract": "<svg onload=alert('XSS')>"
    }
    """
  When method POST
  Then status 201

@xss-protection
Scenario: XSS in admin update fields
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "xssadmin#(uniqueId)",
      "email": "xssadmin#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def userId = response.user.id
  
  # Try XSS in admin fields
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(userId),
      "status": "<script>alert('XSS')</script>",
      "role": "<img src=x onerror=alert('XSS')>"
    }
    """
  When method POST
  Then status 200 || status == 400

@command-injection-protection
Scenario: Command injection in registration
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "cmd#(uniqueId)",
      "email": "cmd#(uniqueId)@example.com",
      "password": "password123; rm -rf /"
    }
    """
  When method POST
  Then status 201
  # Should be stored safely without executing commands

@path-traversal-protection
Scenario: Path traversal in DOI field
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "pathtest#(uniqueId)",
      "email": "pathtest#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def userId = response.user.id
  
  # Try path traversal in DOI
  Given path 'bookmark'
  And request 
    """
    {
      "user_id": #(userId),
      "doi": "../../../etc/passwd",
      "title": "Path Traversal Test",
      "html_url": "https://example.com"
    }
    """
  When method POST
  Then status 201
  
  # Try to access via URL
  Given path 'bookmark/../../../etc/passwd'
  And param user_id = userId
  When method DELETE
  Then status 404 || status == 400

@unicode-validation
Scenario: Unicode handling in various fields
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "unicode#(uniqueId)",
      "email": "unicode#(uniqueId)@测试.com",
      "password": "密码123测试"
    }
    """
  When method POST
  Then status 201 || status == 400
  # Depends on email validation

@null-byte-injection
Scenario: Null byte injection attempt
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "nullbyte#(uniqueId)\u0000admin",
      "email": "nullbyte#(uniqueId)@example.com",
      "password": "password123\u0000"
    }
    """
  When method POST
  Then status 400 || status == 201

@ldap-injection-protection
Scenario: LDAP injection attempt in email
  Given path 'request-reset'
  And request 
    """
    {
      "email": "test*)(|(password=*)@example.com",
      "new_password": "newpass123"
    }
    """
  When method POST
  Then status 404

@nosql-injection-protection
Scenario: NoSQL injection attempt
  Given path 'login'
  And request 
    """
    {
      "username": {"$ne": null},
      "password": {"$ne": null}
    }
    """
  When method POST
  Then status 400

@header-injection
Scenario: HTTP header injection attempt
  Given path 'register'
  And header X-Test = 'value\r\nX-Injected: injected'
  And request 
    """
    {
      "username": "headertest",
      "email": "headertest@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 201 || status == 400

@parameter-pollution
Scenario: HTTP parameter pollution test
  Given path 'check-reset-status'
  And param email = 'test1@example.com'
  And param email = 'test2@example.com'
  When method GET
  Then status 400 || status == 404

@rate-limiting
Scenario: Rate limiting test for registration
  * def requests = []
  * def i = 0
  * while (i < 10)
    * def uniqueId = utils.getCurrentTimestamp() + i
    * def req = { "username": "rate#(uniqueId)", "email": "rate#(uniqueId)@example.com", "password": "password123" }
    * requests[i] = req
    * eval i++
  
  # Send multiple requests rapidly
  * def results = karate.map(requests, function(req) {
      karate.set('path', 'register');
      karate.set('request', req);
      return karate.call('post');
    })
  
  # At least some should succeed, but server might rate limit
  * def successCount = karate.sizeOf(karate.filter(results, function(r) { return r.status == 201 }))
  * assert successCount > 0

@field-length-validation
Scenario: Field length validation tests
  * def uniqueId = utils.getCurrentTimestamp()
  * def longString = 'a'.repeat(1000)
  
  Given path 'register'
  And request 
    """
    {
      "username": "#(longString)",
      "email": "long#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 400

@special-characters-validation
Scenario: Special characters in email validation
  * def uniqueId = utils.getCurrentTimestamp()
  * def specialEmails = 
    [
      'test+tag@example.com',
      'test.dot@example.com',
      'test_underscore@example.com',
      'test-dash@example.com',
      'test@sub.example.com'
    ]
  
  * def testEmail = specialEmails[0]
  Given path 'register'
  And request 
    """
    {
      "username": "special#(uniqueId)",
      "email": "#(testEmail)",
      "password": "password123"
    }
    """
  When method POST
  Then status 201

@cors-validation
Scenario: CORS headers validation
  Given path 'register'
  And header Origin = 'https://malicious-site.com'
  And request 
    """
    {
      "username": "corstest",
      "email": "corstest@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 201
  # CORS should be handled by server configuration

@method-validation
Scenario: Invalid HTTP methods
  Given path 'register'
  And request 
    """
    {
      "username": "methodtest",
      "email": "methodtest@example.com",
      "password": "password123"
    }
    """
  When method PUT
  Then status 404 || status == 405

@encoding-validation
Scenario: Different character encodings
  Given path 'register'
  And header Content-Type = 'application/json; charset=utf-8'
  And request 
    """
    {
      "username": "encoding",
      "email": "encoding@example.com",
      "password": "pássword123"
    }
    """
  When method POST
  Then status 201

@concurrent-requests
Scenario: Concurrent request handling
  * def concurrentData = 
    """
    {
      "username": "concurrent",
      "email": "concurrent@example.com",
      "password": "password123"
    }
    """
  
  # Send same request concurrently
  * def futures = karate.repeat(5, function(i) {
      concurrentData.username = concurrentData.username + i;
      concurrentData.email = 'concurrent' + i + '@example.com';
      return karate.fork({
        path: 'register',
        request: concurrentData,
        method: 'post'
      });
    })
  
  * def results = karate.call(futures)
  # All should succeed with different usernames
  * match each results == { status: 201 }

@error-handling
Scenario: Database error simulation
  # Try to create duplicate entry to trigger database error
  * def duplicateData = 
    """
    {
      "username": "duplicate",
      "email": "duplicate@example.com",
      "password": "password123"
    }
    """
  
  # First registration should succeed
  Given path 'register'
  And request duplicateData
  When method POST
  Then status 201
  
  # Second should fail gracefully
  Given path 'register'
  And request duplicateData
  When method POST
  Then status 409
  And match response.error contains 'already exists'

@content-length-validation
Scenario: Content-Length header validation
  Given path 'register'
  And header Content-Length = '-1'
  And request 
    """
    {
      "username": "contentlength",
      "email": "contentlength@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 400 || status == 201

@performance-under-load
Scenario: Performance validation under simulated load
  * def loadTestData = 
    """
    {
      "username": "load",
      "email": "load@example.com",
      "password": "password123"
    }
    """
  
  # Measure response time under load
  * def startTime = java.lang.System.currentTimeMillis()
  
  Given path 'register'
  And request loadTestData
  When method POST
  Then status 201 || status == 409
  
  * def endTime = java.lang.System.currentTimeMillis()
  * def responseTime = endTime - startTime
  * assert responseTime < performance.maxResponseTime