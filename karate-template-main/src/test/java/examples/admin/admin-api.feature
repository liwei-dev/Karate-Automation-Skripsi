Feature: Admin API - LiweiScholar Application

Background:
  * url baseUrl + apiPath
  * header Content-Type = 'application/json'

@smoke
Scenario: Get all users as admin
  Given path 'admin/users'
  When method GET
  Then status 200
  And match response.users == '#[]'
  And match each response.users contains { id: '#number', username: '#string', email: '#string', role: '#string', status: '#string' }
  # Verify sensitive data is not exposed
  And match each response.users.password == '#notpresent'

@smoke
Scenario: Update user status as admin
  # First create a test user
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "admintest#(uniqueId)",
      "email": "admintest#(uniqueId)@example.com",
      "password": "admintest123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Update user status
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(testUserId),
      "status": "inactive"
    }
    """
  When method POST
  Then status 200
  And match response.user.id == testUserId
  And match response.user.status == 'inactive'

@smoke
Scenario: Update user role as admin
  # First create a test user
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "roletest#(uniqueId)",
      "email": "roletest#(uniqueId)@example.com",
      "password": "roletest123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Update user role
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(testUserId),
      "role": "admin"
    }
    """
  When method POST
  Then status 200
  And match response.user.id == testUserId
  And match response.user.role == 'admin'

@password-reset-approval
Scenario: Approve password reset request
  # First create a user and request password reset
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "resettest#(uniqueId)",
      "email": "resettest#(uniqueId)@example.com",
      "password": "oldpassword123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Request password reset
  Given path 'request-reset'
  And request 
    """
    {
      "email": "#(testUser.email)",
      "new_password": "newpassword123"
    }
    """
  When method POST
  Then status 200
  
  # Admin approves the reset
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(testUserId),
      "reset_action": "approve"
    }
    """
  When method POST
  Then status 200
  And match response.user.status == 'active'
  
  # Verify new password works
  Given path 'login'
  And request { "username": "#(testUser.username)", "password": "newpassword123" }
  When method POST
  Then status 200

@password-reset-rejection
Scenario: Reject password reset request
  # First create a user and request password reset
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "rejecttest#(uniqueId)",
      "email": "rejecttest#(uniqueId)@example.com",
      "password": "oldpassword123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Request password reset
  Given path 'request-reset'
  And request 
    """
    {
      "email": "#(testUser.email)",
      "new_password": "newpassword123"
    }
    """
  When method POST
  Then status 200
  
  # Admin rejects the reset
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(testUserId),
      "reset_action": "reject"
    }
    """
  When method POST
  Then status 200
  And match response.user.status == 'active'
  
  # Verify old password still works
  Given path 'login'
  And request { "username": "#(testUser.username)", "password": "oldpassword123" }
  When method POST
  Then status 200
  
  # Verify new password doesn't work
  Given path 'login'
  And request { "username": "#(testUser.username)", "password": "newpassword123" }
  When method POST
  Then status 401

@validation
Scenario: Update user validation - missing user_id
  Given path 'admin/user/update'
  And request { "status": "inactive" }
  When method POST
  Then status 400
  And match response.error == 'Missing user_id or update fields.'

@validation
Scenario: Update user validation - missing update fields
  Given path 'admin/user/update'
  And request { "user_id": 999999 }
  When method POST
  Then status 400
  And match response.error == 'Missing user_id or update fields.'

@negative
Scenario: Update non-existent user
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": 999999,
      "status": "inactive"
    }
    """
  When method POST
  Then status 404
  And match response.error == 'User not found.'

@negative
Scenario: Approve reset for user with no pending reset
  # Create a user without reset request
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "nopending#(uniqueId)",
      "email": "nopending#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Try to approve non-existent reset
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(testUserId),
      "reset_action": "approve"
    }
    """
  When method POST
  Then status 400
  And match response.error == 'No pending password reset request.'

@boundary
Scenario: Update user with invalid status value
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "invalidstatus#(uniqueId)",
      "email": "invalidstatus#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Try invalid status
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(testUserId),
      "status": "invalid_status"
    }
    """
  When method POST
  Then assert responseStatus == 200 || responseStatus == 400
  # Depends on server validation

@boundary
Scenario: Update user with invalid role value
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "invalidrole#(uniqueId)",
      "email": "invalidrole#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Try invalid role
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(testUserId),
      "role": "invalid_role"
    }
    """
  When method POST
  Then assert responseStatus == 200 || responseStatus == 400
  # Depends on server validation

@edge
Scenario: Update user with null values
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "nullvalues#(uniqueId)",
      "email": "nullvalues#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Try null values
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(testUserId),
      "status": null,
      "role": null
    }
    """
  When method POST
  Then status 400
  And match response.error == 'Missing user_id or update fields.'

@security
Scenario: Admin endpoints SQL injection attempt
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": "1; DROP TABLE users; --",
      "status": "inactive"
    }
    """
  When method POST
  Then assert responseStatus == 400 || responseStatus == 500

@security
Scenario: Admin endpoints XSS attempt
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "xsstest#(uniqueId)",
      "email": "xsstest#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Try XSS in status
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(testUserId),
      "status": "<script>alert('xss')</script>"
    }
    """
  When method POST
  Then assert responseStatus == 200 || responseStatus == 400

@data-types
Scenario: Update user with invalid user_id type
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": "not_a_number",
      "status": "inactive"
    }
    """
  When method POST
  Then status 400

@concurrent-updates
Scenario: Concurrent admin updates (sequentialized for stability)
  # Create a test user
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "concurrent#(uniqueId)",
      "email": "concurrent#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id

  # Update status first
  Given path 'admin/user/update'
  And request { "user_id": #(testUserId), "status": "inactive" }
  When method POST
  Then status 200
  And match response.user.status == 'inactive'

  # Then update role
  Given path 'admin/user/update'
  And request { "user_id": #(testUserId), "role": "admin" }
  When method POST
  Then status 200
  And match response.user.role == 'admin'

@status-transitions
Scenario: Valid status transitions
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "transitions#(uniqueId)",
      "email": "transitions#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id

  # Transition to inactive
  Given path 'admin/user/update'
  And request { "user_id": #(testUserId), "status": "inactive" }
  When method POST
  Then status 200
  And match response.user.status == 'inactive'

  # Transition to active
  Given path 'admin/user/update'
  And request { "user_id": #(testUserId), "status": "active" }
  When method POST
  Then status 200
  And match response.user.status == 'active'

  # Transition to request
  Given path 'admin/user/update'
  And request { "user_id": #(testUserId), "status": "request" }
  When method POST
  Then status 200
  And match response.user.status == 'request'

@legacy-api-compatibility
Scenario: Legacy admin approve reset endpoint
  # First create a user and request password reset
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "legacy#(uniqueId)",
      "email": "legacy#(uniqueId)@example.com",
      "password": "oldpassword123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Request password reset
  Given path 'request-reset'
  And request 
    """
    {
      "email": "#(testUser.email)",
      "new_password": "newpassword123"
    }
    """
  When method POST
  Then status 200
  
  # Test legacy approve endpoint if it exists
  Given path 'admin/approve-reset'
  And request { "user_id": "#(testUserId)" }
  When method POST
  Then assert responseStatus == 200 || responseStatus == 404
  # If 404, legacy endpoint doesn't exist

@performance
Scenario: Admin get users performance
  Given path 'admin/users'
  When method GET
  Then status 200
  And assert responseTime < performance.maxResponseTime

@performance
Scenario: Admin update user performance
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "perfupdate#(uniqueId)",
      "email": "perfupdate#(uniqueId)@example.com",
      "password": "password123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Performance test update
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(testUserId),
      "status": "inactive"
    }
    """
  When method POST
  Then status 200
  And assert responseTime < performance.maxResponseTime

@comprehensive
Scenario: Complete admin workflow for password reset
  # Step 1: Create user
  * def uniqueId = utils.getCurrentTimestamp()
  * def testUser = 
    """
    {
      "username": "fullworkflow#(uniqueId)",
      "email": "fullworkflow#(uniqueId)@example.com",
      "password": "originalpass123"
    }
    """
  
  Given path 'register'
  And request testUser
  When method POST
  Then status 201
  * def testUserId = response.user.id
  
  # Step 2: User requests password reset
  Given path 'request-reset'
  And request 
    """
    {
      "email": "#(testUser.email)",
      "new_password": "newpassword123"
    }
    """
  When method POST
  Then status 200
  
  # Step 3: Check user status is 'request'
  Given path 'admin/users'
  When method GET
  Then status 200
  # Extract the requesting user safely (avoid inline index causing parse issues)
  * def requestUsers = karate.filter(response.users, function(u){ return u.id == testUserId })
  * def requestUser = requestUsers.length > 0 ? requestUsers[0] : null
  * match requestUser != null
  * match requestUser.status == 'request'
  
  # Step 4: Admin approves reset
  Given path 'admin/user/update'
  And request 
    """
    {
      "user_id": #(testUserId),
      "reset_action": "approve"
    }
    """
  When method POST
  Then status 200
  And match response.user.status == 'active'
  
  # Step 5: Verify user can login with new password
  Given path 'login'
  And request { "username": "#(testUser.username)", "password": "newpassword123" }
  When method POST
  Then status 200
  
  # Step 6: Verify old password no longer works
  Given path 'login'
  And request { "username": "#(testUser.username)", "password": "originalpass123" }
  When method POST
  Then status 401