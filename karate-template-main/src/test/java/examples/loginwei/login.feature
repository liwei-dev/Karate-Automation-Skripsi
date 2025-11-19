Feature: User Login API - LiweiScholar Application

Background:
  * url baseUrl + apiPath
  * header Content-Type = 'application/json'

@smoke @login @positive
Scenario: Successful login with valid credentials
  # Register a fresh user to avoid interference from other tests
  * def uniqueId = utils.getCurrentTimestamp()
  * def newUser = 
    """
    { "username": "#('loginuser' + uniqueId)",
      "email": "#('loginuser' + uniqueId + '@example.com')",
      "password": "LoginPass123" }
    """
  Given path 'register'
  And request newUser
  When method post
  Then status 201

  * def loginPayload = { username: '#(newUser.username)', password: 'LoginPass123' }
  Given path 'login'
  And request loginPayload
  When method post
  Then status 200
  And match response.user.username == newUser.username
  And match response.user.email == newUser.email
  And match response.user.role == '#string'
  And match response.user.status == 'active'
  And match response.user.id == '#number'
  And match response.user.password == '#notpresent'

@login @negative
Scenario: Login validation - all fields required
  Given path 'login'
  And request { username: 'liwei' }
  When method post
  Then status 400
  And match response.error contains 'All fields required'

@login @negative
Scenario: Login with invalid username
  Given path 'login'
  And request { username: 'nonexistentuser', password: '#(testUsers.validUser.password)' }
  When method post
  Then assert responseStatus == 401 || responseStatus == 403
  * def err = response.error
  * assert err.contains('Invalid credentials') || err.contains('Account status')

@login @negative
Scenario: Login with invalid password
  Given path 'login'
  And request { username: '#(testUsers.validUser.username)', password: 'wrongpassword' }
  When method post
  Then assert responseStatus == 401 || responseStatus == 403
  * def err = response.error
  * assert err.contains('Invalid credentials') || err.contains('Account status')

@login @performance
Scenario: Login performance
  # Use a fresh temp user to ensure a clean 200 for perf
  * def uid = utils.getCurrentTimestamp()
  * def perfUser = { username: '#("perfuser" + uid)', email: '#("perfuser" + uid + "@example.com")', password: 'PerfPass123' }
  Given path 'register'
  And request perfUser
  When method post
  Then assert responseStatus == 201 || responseStatus == 409

  # Login with that user and assert timing
  Given path 'login'
  And request { username: '#(perfUser.username)', password: 'PerfPass123' }
  When method post
  Then status 200
  And assert responseTime < performance.maxResponseTime
