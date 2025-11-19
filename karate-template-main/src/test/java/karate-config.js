function fn() {
  var env = karate.env; // get system property 'karate.env'
  karate.log('karate.env system property was:', env);
  if (!env) {
    env = 'dev';
  }
  
  // Base configuration for LiweiScholar Application
  var config = {
    env: env,
        // API Base URLs for LiweiScholar
  baseUrl: 'http://liweischolar.my.id:80',
    apiPath: '/api',
    
    // DBLP API Configuration
    dblpBaseUrl: 'https://dblp.org/search',
    dblpEndpoints: {
      publication: '/publ/api',
      author: '/author/api',
      venue: '/venue/api'
    },
    
    // Default timeouts (in milliseconds)
    connectTimeout: 10000,
    readTimeout: 30000,
    
    // Default headers
    defaultHeaders: {
      'Content-Type': 'application/json',
      'Accept': 'application/json'
    },
    
    // Test data for LiweiScholar App
    testUsers: {
      validUser: {
        // API / non-UI default identity (per user request): sisil
        username: 'sisil',
        password: '1111111',
        email: 'sisil@gmail.com'
      },
      validUserForReset: {
        // API password reset target must NOT be liwei; use sisil
        email: 'sisil@gmail.com',
        // choose a valid >=8 char new password for positive reset flows
        new_password: '11111111'
      },
      invalidUser: {
        username: 'invaliduser',
        password: 'wrongpass',
        email: 'invalid@test.com'
      },
      testUser: {
        username: 'testuser' + java.lang.System.currentTimeMillis(),
        password: 'testpass123',
        email: 'test' + java.lang.System.currentTimeMillis() + '@example.com'
      }
    },
    
    // Performance thresholds for LiweiScholar
    performance: {
      maxResponseTime: 5000, // 5 seconds for academic search API
      maxDbQueryTime: 3000,
      minThroughput: 5
    },
    
    // Validation rules matching the application
    validation: {
      minPasswordLength: 8,
      usernamePattern: /^[a-z0-9]+$/,
      emailPattern: /^[^\s@]+@[^\s@]+\.[^\s@]+$/
    },
    
    // Sample test data for bookmarks
    sampleBookmark: {
      doi: '10.1109/TEST.2025.123456',
      title: 'Test Article for Karate Testing',
      html_url: 'https://ieeexplore.ieee.org/document/test123456',
      authors: '[{"full_name": "Test Author"}]',
      publication_title: 'IEEE Test Journal',
      abstract: 'This is a test article for Karate API testing purposes.'
    },
    // Stable timestamp for test user identity across scenarios/features
    testUserTs: java.lang.System.currentTimeMillis()
  };
  
  // Environment-specific configurations
  if (env == 'dev') {
  config.baseUrl = 'http://liweischolar.my.id:80';
    config.connectTimeout = 15000;
    config.readTimeout = 30000;
    karate.configure('retry', { count: 3, interval: 2000 });
    
  } else if (env == 'staging') {
  config.baseUrl = 'http://liweischolar.my.id:80';
    config.connectTimeout = 10000;
    config.readTimeout = 25000;
    karate.configure('retry', { count: 2, interval: 3000 });
    
  } else if (env == 'prod') {
  config.baseUrl = 'http://liweischolar.my.id:80';
    config.connectTimeout = 8000;
    config.readTimeout = 20000;
    config.performance.maxResponseTime = 3000; // Stricter for production
    karate.configure('retry', { count: 1, interval: 5000 });
    
  } else if (env == 'local') {
    config.baseUrl = 'http://localhost:3001';
    config.connectTimeout = 5000;
    config.readTimeout = 15000;
    karate.configure('retry', { count: 5, interval: 1000 });
  }
  
  // Configure global settings
  karate.configure('connectTimeout', config.connectTimeout);
  karate.configure('readTimeout', config.readTimeout);
  karate.configure('headers', config.defaultHeaders);
  
  // Add utility functions for LiweiScholar app
  config.utils = {
    generateRandomEmail: function() {
      return 'test' + java.lang.System.currentTimeMillis() + '@stu.untar.ac.id';
    },
    generateRandomUsername: function() {
      return 'user' + java.lang.System.currentTimeMillis();
    },
    generateValidPassword: function() {
      return 'testpass' + java.lang.System.currentTimeMillis();
    },
    getCurrentTimestamp: function() {
      return java.lang.System.currentTimeMillis();
    },
    sleep: function(ms) {
      java.lang.Thread.sleep(ms);
    },
    validateEmail: function(email) {
      return config.validation.emailPattern.test(email);
    },
    validateUsername: function(username) {
      return config.validation.usernamePattern.test(username);
    },
    validatePassword: function(password) {
      return password && password.length >= config.validation.minPasswordLength;
    }
  };
  
  karate.log('Configuration loaded for LiweiScholar application, environment:', env);
  karate.log('Base URL:', config.baseUrl);
  karate.log('API Path:', config.apiPath);
  
  return config;
}