Feature: LiweiScholar API tests (no UI)

  Background:
    # baseUrl and apiPath come from karate-config.js
    * def base = baseUrl
    * def apiBase = baseUrl + apiPath
    * configure headers = { 'Content-Type': 'application/json', 'Accept': 'application/json' }
    * configure retry = { count: 2, interval: 800 }
  # stable test identity across all scenarios via callonce helper
  * def init = callonce read('classpath:examples/api/helpers.js')
  * def now = init.now
    * def uname = 'apitest' + now
    * def email = 'apitest' + now + '@example.com'
    * def pass = 'pass' + now
    * def newPass = 'ApiTestNew123'

  Scenario: Register and Login (happy path)
    Given url apiBase + '/register'
    And request { username: '#(uname)', password: '#(pass)', email: '#(email)' }
    When method post
    Then status 201 || status 409
    * def userId = response.user ? response.user.id : null

    # Login to obtain user and id (handles both 201 and 409 paths)
    Given url apiBase + '/login'
    And request { username: '#(uname)', password: '#(pass)' }
    When method post
    Then status 200
    And match response == { user: { id: '#number', username: '#(uname)', email: '#(email)', role: '#string', status: '#string' } }
    * if (userId == null) userId = response.user.id
    * def user_id = userId

  Scenario: Bookmarks CRUD for created user
    # Login to get user_id (re-usable across scenarios)
    Given url apiBase + '/login'
    And request { username: '#(uname)', password: '#(pass)' }
    When method post
    Then status 200
    * def user_id = response.user.id

    # Add bookmark
    * def bm = karate.get('sampleBookmark')
    Given url apiBase + '/bookmark'
    And request { user_id: '#(user_id)', doi: '#(bm.doi)', title: '#(bm.title)', html_url: '#(bm.html_url)', authors: '#(bm.authors)', publication_title: '#(bm.publication_title)', abstract: '#(bm.abstract)' }
    When method post
    Then status 201

    # List bookmarks and verify
    Given url apiBase + '/bookmarks'
    And param user_id = user_id
    When method get
    Then status 200
    And match response.bookmarks[*].doi contains bm.doi

    # Remove bookmark by doi
  # URL-encode DOI to avoid path segment issues with '/'
  * def encodedDoi = java.net.URLEncoder.encode(bm.doi, 'UTF-8')
  Given url apiBase
  And path 'bookmark', encodedDoi
    And param user_id = user_id
    When method delete
    Then status 200

    # Verify removed
    Given url apiBase + '/bookmarks'
    And param user_id = user_id
    When method get
    Then status 200
    And match response.bookmarks[*].doi !contains bm.doi

  Scenario: Password reset request -> approve -> login with new password
    # Ensure we have user context
    Given url apiBase + '/login'
    And request { username: '#(uname)', password: '#(pass)' }
    When method post
    Then status 200
    * def user_id = response.user.id
    * def email = response.user.email

    # Request reset with a new password
  # newPass comes from Background so it can be reused in later scenarios
    Given url apiBase + '/request-reset'
    And request { email: '#(email)', new_password: '#(newPass)' }
    When method post
    Then status 200

    # Status should be 'request'
    Given url apiBase + '/check-reset-status'
    And param email = email
    When method get
    Then status 200
    And match response.status == 'request'

    # Login should be blocked while status is request
    Given url apiBase + '/login'
    And request { username: '#(uname)', password: '#(pass)' }
    When method post
    Then status 403
    And match response.error contains 'Account status: request'

    # Approve reset
    Given url apiBase + '/admin/approve-reset'
    And request { user_id: '#(user_id)' }
    When method post
    Then status 200

    # Now login with new password works
    Given url apiBase + '/login'
    And request { username: '#(uname)', password: '#(newPass)' }
    When method post
    Then status 200
    And match response.user.status == 'active'

  Scenario: Admin update role and status for user
    # Get user id
    Given url apiBase + '/login'
    And request { username: '#(uname)', password: '#(newPass)' }
    When method post
    Then status 200
    * def user_id = response.user.id

    # Update role to administrator and enforce active status
    Given url apiBase + '/admin/user/update'
    And request { user_id: '#(user_id)', role: 'administrator', status: 'active' }
    When method post
    Then status 200
    And match response.user == { id: '#(user_id)', username: '#(uname)', email: '#(email)', role: 'administrator', status: 'active' }

    # Verify in admin list
    Given url apiBase + '/admin/users'
    When method get
    Then status 200
    And match response.users[*] contains { id: '#(user_id)', username: '#(uname)', email: '#(email)', role: 'administrator', status: 'active' }

  Scenario: IEEE callback HTML echo endpoint
    Given url base + '/api/ieee-callback'
    And param code = '123'
    And param state = 'abc'
    When method get
    Then status 200
    And match response contains 'IEEE API CALLBACK'

  # =====================
  # Negative test scenarios
  # =====================

  Scenario: Register fails with invalid username pattern (uppercase/dash)
    Given url apiBase + '/register'
    And request { username: '#("BadUser-" + now)', password: 'validpass123', email: '#("bad" + now + "@example.com")' }
    When method post
    Then status 400
    And match response.error contains 'lowercase letters and numbers'

  Scenario: Register fails with short password (< 8)
    Given url apiBase + '/register'
    And request { username: '#("shortpass" + now)', password: 'short7', email: '#("short" + now + "@example.com")' }
    When method post
    Then status 400
    And match response.error contains 'at least 8 characters'

  Scenario: Register fails when missing required fields
    Given url apiBase + '/register'
    And request { username: '#("missingfields" + now)' }
    When method post
    Then status 400
    And match response.error contains 'All fields required'

  Scenario: Login fails when fields missing
    Given url apiBase + '/login'
    And request {}
    When method post
    Then status 400
    And match response.error contains 'All fields required'

  Scenario: Login fails for unknown user
    Given url apiBase + '/login'
    And request { username: '#("unknown" + now)', password: 'whatever123' }
    When method post
    Then status 401
    And match response.error == 'Invalid credentials.'

  Scenario: Login fails for known user with wrong password
    # user created in the first positive scenario (Register and Login)
    Given url apiBase + '/login'
    And request { username: '#(uname)', password: 'wrongpass123' }
    When method post
    Then status 401
    And match response.error == 'Invalid credentials.'

  Scenario: Bookmarks add fails with missing fields (no html_url)
    # login to get user_id
    Given url apiBase + '/login'
    And request { username: '#(uname)', password: '#(newPass)' }
    When method post
    Then status 200
    * def user_id = response.user.id
    # Attempt to add bookmark without html_url
    Given url apiBase + '/bookmark'
  And request { user_id: '#(user_id)', doi: '#("10.1000/xyz." + now)', title: '#("Bad Bookmark " + now)' }
    When method post
    Then status 400
    And match response.error contains 'Missing required fields'

  Scenario: Delete bookmark fails for non-existent DOI
    # login to get user_id
    Given url apiBase + '/login'
    And request { username: '#(uname)', password: '#(newPass)' }
    When method post
    Then status 200
    * def user_id = response.user.id
    * def missingDoi = '10.1109/DOES.NOT.EXIST.' + now
    * def encodedMissingDoi = java.net.URLEncoder.encode(missingDoi, 'UTF-8')
    Given url apiBase
    And path 'bookmark', encodedMissingDoi
    And param user_id = user_id
    When method delete
    Then status 404
    And match response.error == 'Bookmark not found.'

  Scenario: Request password reset fails when fields missing
    Given url apiBase + '/request-reset'
    And request {}
    When method post
    Then status 400
    And match response.error contains 'Email and new password required'

  Scenario: Request password reset fails with short password
    Given url apiBase + '/request-reset'
    And request { email: '#(email)', new_password: 'short7' }
    When method post
    Then status 400
    And match response.error contains 'at least 8 characters'

  Scenario: Request password reset fails for unknown email
    Given url apiBase + '/request-reset'
    And request { email: '#("no" + now + "@example.com")', new_password: 'SomeValid123' }
    When method post
    Then status 404
    And match response.error == 'User not found.'

  Scenario: Approve reset fails with missing user_id
    Given url apiBase + '/admin/approve-reset'
    And request {}
    When method post
    Then status 400
    And match response.error contains 'user_id required'

  Scenario: Approve reset fails for non-existent user
    Given url apiBase + '/admin/approve-reset'
    And request { user_id: 999999999 }
    When method post
    Then status 404
    And match response.error == 'User not found.'

  Scenario: Approve reset fails when no pending password
    # create a fresh user, but do not request reset
    * def tmpUser = 'nopending' + now
    * def tmpEmail = 'nopending' + now + '@example.com'
    Given url apiBase + '/register'
    And request { username: '#(tmpUser)', password: 'ValidPass123', email: '#(tmpEmail)' }
    When method post
    Then status 201 || status 409
    * def tmpId = response.user ? response.user.id : null
    # obtain id if needed
    Given url apiBase + '/login'
    And request { username: '#(tmpUser)', password: 'ValidPass123' }
    When method post
    Then status 200
    * if (tmpId == null) tmpId = response.user.id
    # Now approve without pending
    Given url apiBase + '/admin/approve-reset'
    And request { user_id: '#(tmpId)' }
    When method post
    Then status 400
    And match response.error contains 'No pending password reset request'

  Scenario: Admin update fails with missing user_id
    Given url apiBase + '/admin/user/update'
    And request { status: 'inactive' }
    When method post
    Then status 400
    And match response.error contains 'Missing user_id'

  Scenario: Admin update fails for non-existent user
    Given url apiBase + '/admin/user/update'
    And request { user_id: 999999999, status: 'inactive' }
    When method post
    Then status 404
    And match response.error == 'User not found.'

  Scenario: Check reset status fails when email missing
    Given url apiBase + '/check-reset-status'
    When method get
    Then status 400
    And match response.error == 'Email required.'

  Scenario: Check reset status fails for unknown email
    Given url apiBase + '/check-reset-status'
    And param email = 'unknown' + now + '@example.com'
    When method get
    Then status 404
    And match response.error == 'User not found.'
