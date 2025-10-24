require "test_helper"

module Api
  module V1
    # Test authentication security for blob endpoints
    class BlobsControllerTest < ActionDispatch::IntegrationTest
      setup do
        # Set the auth token for testing
        Rails.application.config.auth_token = "test_auth_token_123"
      end

      # Test POST /api/v1/blobs without authentication
      test "POST blobs should require authentication" do
        post "/api/v1/blobs", 
             params: { id: "test-blob", data: "SGVsbG8gV29ybGQh" },
             headers: { "Content-Type" => "application/json" }
        
        assert_response :unauthorized
        response_body = JSON.parse(response.body)
        assert_equal "Unauthorized", response_body["error"]
        assert_equal "Authorization header is required", response_body["message"]
      end

      # Test POST /api/v1/blobs with invalid authorization format
      test "POST blobs should reject invalid authorization format" do
        post "/api/v1/blobs", 
             params: { id: "test-blob", data: "SGVsbG8gV29ybGQh" },
             headers: { 
               "Content-Type" => "application/json",
               "Authorization" => "InvalidFormat test_auth_token_123"
             }
        
        assert_response :unauthorized
        response_body = JSON.parse(response.body)
        assert_equal "Unauthorized", response_body["error"]
        assert_equal "Invalid authorization format. Expected: Bearer <token>", response_body["message"]
      end

      # Test POST /api/v1/blobs with wrong token
      test "POST blobs should reject wrong authentication token" do
        post "/api/v1/blobs", 
             params: { id: "test-blob", data: "SGVsbG8gV29ybGQh" },
             headers: { 
               "Content-Type" => "application/json",
               "Authorization" => "Bearer wrong_token"
             }
        
        assert_response :unauthorized
        response_body = JSON.parse(response.body)
        assert_equal "Unauthorized", response_body["error"]
        assert_equal "Invalid authentication token", response_body["message"]
      end

      # Test GET /api/v1/blobs/:id without authentication
      test "GET blobs should require authentication" do
        get "/api/v1/blobs/test-blob"
        
        assert_response :unauthorized
        response_body = JSON.parse(response.body)
        assert_equal "Unauthorized", response_body["error"]
        assert_equal "Authorization header is required", response_body["message"]
      end

      # Test GET /api/v1/blobs/:id with invalid authorization format
      test "GET blobs should reject invalid authorization format" do
        get "/api/v1/blobs/test-blob",
            headers: { "Authorization" => "InvalidFormat test_auth_token_123" }
        
        assert_response :unauthorized
        response_body = JSON.parse(response.body)
        assert_equal "Unauthorized", response_body["error"]
        assert_equal "Invalid authorization format. Expected: Bearer <token>", response_body["message"]
      end

      # Test GET /api/v1/blobs/:id with wrong token
      test "GET blobs should reject wrong authentication token" do
        get "/api/v1/blobs/test-blob",
            headers: { "Authorization" => "Bearer wrong_token" }
        
        assert_response :unauthorized
        response_body = JSON.parse(response.body)
        assert_equal "Unauthorized", response_body["error"]
        assert_equal "Invalid authentication token", response_body["message"]
      end
    end
  end
end
