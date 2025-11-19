Feature: User Registration API - LiweiScholar Application

Background:
  * url baseUrl + apiPath
  * header Content-Type = 'application/json'

@smoke
Scenario: Register new user with valid data
  * def uniqueId = utils.getCurrentTimestamp()
  * def newUser = 
    """
    {
      "username": "#('testuser' + uniqueId)",
      "email": "#('test' + uniqueId + '@stu.untar.ac.id')",
      "password": "testpassword123"
    }
    """
  
  Given path 'register'
  And request newUser
  When method POST
  Then status 201
  And match response.user.username == newUser.username
  And match response.user.email == newUser.email
  And match response.user.role == 'visitor'
  And match response.user.status == 'active'
  And match response.user.id == '#number'
  And match response.user.password == '#notpresent'

@smoke
Scenario: Registration validation - all fields required
  Given path 'register'
  And request { "username": "test", "password": "password123" }
  When method POST
  Then status 400
  And match response.error == 'All fields required.'

Scenario: Registration validation - missing username
  Given path 'register'
  And request { "email": "test@example.com", "password": "password123" }
  When method POST
  Then status 400
  And match response.error == 'All fields required.'

Scenario: Registration validation - missing email
  Given path 'register'
  And request { "username": "testuser", "password": "password123" }
  When method POST
  Then status 400
  And match response.error == 'All fields required.'

Scenario: Registration validation - missing password
  Given path 'register'
  And request { "username": "testuser", "email": "test@example.com" }
  When method POST
  Then status 400
  And match response.error == 'All fields required.'

@validation
Scenario: Registration validation - password too short
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "test#(uniqueId)",
      "email": "test#(uniqueId)@example.com",
      "password": "1234567"
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Password must be at least 8 characters long.'

@validation
Scenario: Registration validation - username with uppercase letters
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "TestUser#(uniqueId)",
      "email": "test#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Username may contain only lowercase letters and numbers (a-z, 0-9).'

@validation
Scenario: Registration validation - username with special characters
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "test-user@#(uniqueId)",
      "email": "test#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Username may contain only lowercase letters and numbers (a-z, 0-9).'

@validation
Scenario: Registration validation - username with spaces
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "test user#(uniqueId)",
      "email": "test#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Username may contain only lowercase letters and numbers (a-z, 0-9).'

@conflict
Scenario: Registration conflict - duplicate username
  * def uniqueId = utils.getCurrentTimestamp()
  * def newUser = 
    """
    {
      "username": "#('duplicate' + uniqueId)",
      "email": "#('first' + uniqueId + '@example.com')",
      "password": "password123"
    }
    """
  
  # Register first user
  Given path 'register'
  And request newUser
  When method POST
  Then status 201
  
  # Try to register with same username but different email
  * def duplicateUser = 
    """
    {
      "username": "#('duplicate' + uniqueId)",
      "email": "#('second' + uniqueId + '@example.com')",
      "password": "password456"
    }
    """
  
  Given path 'register'
  And request duplicateUser
  When method POST
  Then status 409
  And match response.error == 'Username or email already exists.'

@conflict
Scenario: Registration conflict - duplicate email
  * def uniqueId = utils.getCurrentTimestamp()
  * def duplicateEmail = "#('duplicate' + uniqueId + '@example.com')"
  * def firstUser = 
    """
    {
      "username": "#('first' + uniqueId)",
      "email": "#(duplicateEmail)",
      "password": "password123"
    }
    """
  
  # Register first user
  Given path 'register'
  And request firstUser
  When method POST
  Then assert responseStatus == 201 || responseStatus == 409
  
  # Try to register with same email but different username
  * def secondUser = 
    """
    {
      "username": "#('second' + uniqueId)",
      "email": "#(duplicateEmail)",
      "password": "password456"
    }
    """
  
  Given path 'register'
  And request secondUser
  When method POST
  Then status 409
  And match response.error == 'Username or email already exists.'

@boundary
Scenario: Registration boundary - minimum valid password
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "#('minpass' + uniqueId)",
      "email": "#('minpass' + uniqueId + '@example.com')",
      "password": "12345678"
    }
    """
  When method POST
  Then status 201
  And match response.user.username == "#('minpass' + uniqueId)"

@boundary
Scenario: Registration boundary - single character username
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "a",
      "email": "single#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then assert responseStatus == 201 || responseStatus == 409
  * if (responseStatus == 201) karate.match(response.user.username, 'a')
  * if (responseStatus == 409) karate.match(response.error, 'Username or email already exists.')

@boundary
Scenario: Registration boundary - numeric only username
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "#('' + uniqueId)",
      "email": "#('numeric' + uniqueId + '@example.com')",
      "password": "password123"
    }
    """
  When method POST
  Then status 201
  And match response.user.username == "#('' + uniqueId)"

@edge
Scenario: Registration edge case - empty strings
  Given path 'register'
  And request 
    """
    {
      "username": "",
      "email": "",
      "password": ""
    }
    """
  When method POST
  Then status 400
  And match response.error == 'All fields required.'

@edge
Scenario: Registration edge case - null values
  Given path 'register'
  And request 
    """
    {
      "username": null,
      "email": null,
      "password": null
    }
    """
  When method POST
  Then status 400
  And match response.error == 'All fields required.'

@edge
Scenario: Registration edge case - whitespace only username
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "   ",
      "email": "whitespace#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Username may contain only lowercase letters and numbers (a-z, 0-9).'

@security
Scenario: Registration security - SQL injection attempt in username
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "admin'; DROP TABLE users; --",
      "email": "sql#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Username may contain only lowercase letters and numbers (a-z, 0-9).'

@security
Scenario: Registration security - XSS attempt in username
  * def uniqueId = utils.getCurrentTimestamp()
  
  Given path 'register'
  And request 
    """
    {
      "username": "<script>alert('xss')</script>",
      "email": "xss#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Username may contain only lowercase letters and numbers (a-z, 0-9).'

@performance
Scenario: Registration performance - response time check
  * def uniqueId = utils.getCurrentTimestamp()
  * def perfUser = 
    """
    {
      "username": "#('perftest' + uniqueId)",
      "email": "#('perftest' + uniqueId + '@example.com')",
      "password": "password123"
    }
    """
  
  Given path 'register'
  And request perfUser
  When method POST
  Then status 201
  And assert responseTime < performance.maxResponseTime

@comprehensive
Scenario: Registration comprehensive - verify user defaults
  * def uniqueId = utils.getCurrentTimestamp()
  * def comprehensiveUser = 
    """
    {
      "username": "#('comprehensive' + uniqueId)",
      "email": "#('comprehensive' + uniqueId + '@stu.untar.ac.id')",
      "password": "comprehensive123"
    }
    """
  
  Given path 'register'
  And request comprehensiveUser
  When method POST
  Then status 201
  And match response == 
    """
    {
      "user": {
        "id": "#number",
        "username": "#('comprehensive' + uniqueId)",
        "email": "#('comprehensive' + uniqueId + '@stu.untar.ac.id')",
        "role": "visitor",
        "status": "active"
      }
    }
    """
  # Verify sensitive data is not exposed
  And match response.user.password == '#notpresent'
  And match response.user.pending_password == '#notpresent'