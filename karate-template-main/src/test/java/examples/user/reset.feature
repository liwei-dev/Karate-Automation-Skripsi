Feature: Password Reset API - LiweiScholar Application

Background:
  * url baseUrl + apiPath
  * header Content-Type = 'application/json'

@smoke
Scenario: Request password reset with valid registered email
  * def resetPayload = testUsers.validUserForReset
  
  Given path 'request-reset'
  And request resetPayload
  When method POST
  Then status 200
  And match response.message == 'Reset request sent. Await admin approval.'

@smoke
Scenario: Check reset status for pending request
  * def resetRequest = testUsers.validUserForReset
  
  # First make a reset request
  Given path 'request-reset'
  And request resetRequest
  When method POST
  Then status 200
  
  # Then check status
  Given path 'check-reset-status'
  And param email = resetRequest.email
  When method GET
  Then status 200
  And match response.status == 'request'

@validation
Scenario: Request reset validation - all fields required
  Given path 'request-reset'
  And request { "email": "sisil@gmail.com	" }
  When method POST
  Then status 400
  And match response.error == 'Email and new password required.'

Scenario: Request reset validation - missing email
  Given path 'request-reset'
  And request { "new_password": "825220055" }
  When method POST
  Then status 400
  And match response.error == 'Email and new password required.'

Scenario: Request reset validation - missing new password
  Given path 'request-reset'
  And request { "email": "sisil@gmail.com	" }
  When method POST
  Then status 400
  And match response.error == 'Email and new password required.'

@validation
Scenario: Request reset validation - password too short
  Given path 'request-reset'
  And request 
    """
    {
      "email": "sisil@gmail.com	",
      "new_password": "1234567"
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Password must be at least 8 characters long.'

@negative
Scenario: Request reset with unregistered email
  Given path 'request-reset'
  And request 
    """
    {
      "email": "unregistered@example.com",
      "new_password": "newpassword123"
    }
    """
  When method POST
  Then status 404
  And match response.error == 'User not found.'

@negative
Scenario: Check reset status with unregistered email
  Given path 'check-reset-status'
  And param email = 'unregistered@example.com'
  When method GET
  Then status 404
  And match response.error == 'User not found.'

@validation
Scenario: Request reset with empty email
  Given path 'request-reset'
  And request 
    """
    {
      "email": "",
      "new_password": "newpassword123"
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Email and new password required.'

@validation
Scenario: Request reset with empty password
  Given path 'request-reset'
  And request 
    """
    {
      "email": "sisil@gmail.com	",
      "new_password": ""
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Email and new password required.'

@validation
Scenario: Request reset with null values
  Given path 'request-reset'
  And request 
    """
    {
      "email": null,
      "new_password": null
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Email and new password required.'

@edge
Scenario: Request reset with whitespace email
  Given path 'request-reset'
  And request 
    """
    {
      "email": "   ",
      "new_password": "newpassword123"
    }
    """
  When method POST
  Then status 404
  And match response.error == 'User not found.'

@edge
Scenario: Request reset with whitespace password
  Given path 'request-reset'
  And request 
    """
    {
      "email": "sisil@gmail.com	",
      "new_password": "   "
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Password must be at least 8 characters long.'

@boundary
Scenario: Request reset with minimum valid password (8 characters)
  Given path 'request-reset'
  And request 
    """
    {
      "email": "#(testUsers.validUserForReset.email)",
      "new_password": "12345678"
    }
    """
  When method POST
  Then status 200
  And match response.message == 'Reset request sent. Await admin approval.'

@boundary
Scenario: Request reset with very long password
  * def longPassword = 'a'.repeat(1000)
  
  Given path 'request-reset'
  And request 
    """
    {
      "email": "#(testUsers.validUserForReset.email)",
      "new_password": "#(longPassword)"
    }
    """
  When method POST
  Then assert responseStatus == 200 || responseStatus == 400
  # Either validation error or accepted depending on server limits

@security
Scenario: Request reset SQL injection attempt in email
  Given path 'request-reset'
  And request 
    """
    {
      "email": "admin'; DROP TABLE users; --",
      "new_password": "newpassword123"
    }
    """
  When method POST
  Then status 404
  And match response.error == 'User not found.'

@security
Scenario: Request reset XSS attempt in email
  Given path 'request-reset'
  And request 
    """
    {
      "email": "<script>alert('xss')</script>",
      "new_password": "newpassword123"
    }
    """
  When method POST
  Then status 404
  And match response.error == 'User not found.'

@security
Scenario: Request reset with malicious password content
  Given path 'request-reset'
  And request 
    """
    {
      "email": "#(testUsers.validUserForReset.email)",
      "new_password": "<script>alert('xss')</script>"
    }
    """
  When method POST
  Then assert responseStatus == 200 || responseStatus == 400
  And match response.message == 'Reset request sent. Await admin approval.'

@special-chars
Scenario: Request reset with special characters in password
  Given path 'request-reset'
  And request 
    """
    {
      "email": "#(testUsers.validUserForReset.email)",
      "new_password": "special@#$%^&*()123"
    }
    """
  When method POST
  Then status 200
  And match response.message == 'Reset request sent. Await admin approval.'

@unicode
Scenario: Request reset with unicode characters in password
  Given path 'request-reset'
  And request 
    """
    {
      "email": "#(testUsers.validUserForReset.email)",
      "new_password": "密码测试1234"
    }
    """
  When method POST
  Then status 200
  And match response.message == 'Reset request sent. Await admin approval.'

@case-sensitivity
Scenario: Check reset status with different email case
  # First make a reset request
  Given path 'request-reset'
  And request 
    """
    {
      "email": "#(testUsers.validUserForReset.email)",
      "new_password": "newpassword123"
    }
    """
  When method POST
  Then status 200
  
  # Check status with different case
  Given path 'check-reset-status'
  And param email = testUsers.validUserForReset.email.toUpperCase()
  When method GET
  Then assert responseStatus == 200 || responseStatus == 404
  # Depends on email case sensitivity implementation

@multiple-requests
Scenario: Multiple reset requests for same email
  * def resetPayload = 
    """
    {
      "email": "#(testUsers.validUserForReset.email)",
      "new_password": "firstrequest123"
    }
    """
  
  # First request
  Given path 'request-reset'
  And request resetPayload
  When method POST
  Then assert responseStatus == 200 || responseStatus == 403
  
  # Second request with different password
  * resetPayload.new_password = 'secondrequest456'
  Given path 'request-reset'
  And request resetPayload
  When method POST
  Then status 200
  # Should overwrite the first request

@check-status-validation
Scenario: Check reset status validation - missing email parameter
  Given path 'check-reset-status'
  When method GET
  Then status 400
  And match response.error == 'Email required.'

@check-status-validation
Scenario: Check reset status validation - empty email parameter
  Given path 'check-reset-status'
  And param email = ''
  When method GET
  Then status 400
  And match response.error == 'Email required.'

@comprehensive
Scenario: Complete password reset workflow simulation
  * def resetEmail = testUsers.validUserForReset.email
  * def newPassword = testUsers.validUserForReset.new_password
  
  # Step 1: Request password reset
  Given path 'request-reset'
  And request { "email": "#(resetEmail)", "new_password": "#(newPassword)" }
  When method POST
  Then status 200
  And match response.message == 'Reset request sent. Await admin approval.'
  
  # Step 2: Check status (should be 'request')
  Given path 'check-reset-status'
  And param email = resetEmail
  When method GET
  Then status 200
  And match response.status == 'request'
  
  # Step 3: Verify old password still works (reset not yet approved)
  Given path 'login'
  And request { "username": "#(testUsers.validUser.username)", "password": "#(testUsers.validUser.password)" }
  When method POST
  Then assert responseStatus == 200 || responseStatus == 403
  
  # Step 4: Verify new password doesn't work yet
  Given path 'login'
  And request { "username": "#(testUsers.validUser.username)", "password": "#(newPassword)" }
  When method POST
  Then assert responseStatus == 401 || responseStatus == 403
  And assert response.error == 'Invalid credentials.' || response.error == 'Account status: request. Please contact admin.'

@performance
Scenario: Reset request response time validation
  * def resetPayload = 
    """
    {
      "email": "#(testUsers.validUserForReset.email)",
      "new_password": "performance123"
    }
    """
  
  Given path 'request-reset'
  And request resetPayload
  When method POST
  Then status 200
  And assert responseTime < performance.maxResponseTime

@performance
Scenario: Check status response time validation
  Given path 'check-reset-status'
  And param email = testUsers.validUserForReset.email
  When method GET
  Then status 200
  And assert responseTime < performance.maxResponseTime