module Api
  module V1
    # Base controller for secure API endpoints with authentication
    class SecureApiController < ApplicationController
      # Require authentication for all secure API operations
      before_action :authenticate_blob_access!
      
      private
      
      # Authenticate blob access using Bearer token
      def authenticate_blob_access!
        # Extract Bearer token from Authorization header
        auth_header = request.headers['Authorization']
        
        # Check if Authorization header is present
        if auth_header.blank?
          render json: { 
            error: 'Unauthorized', 
            message: 'Authorization header is required' 
          }, status: :unauthorized
          return
        end
        
        # Extract token from "Bearer <token>" format
        token = auth_header.sub(/^Bearer\s+/i, '')
        
        # Validate token
        expected_token = ENV['AUTH_TOKEN'] || 'simple_drive_secret_token_2024'
        
        unless token == expected_token
          render json: { 
            error: 'Unauthorized', 
            message: 'Invalid authentication token' 
          }, status: :unauthorized
          return
        end
        
        # Authentication successful
        true
      end
      
      # Get storage manager instance
      # @return [Storage::StorageManager] Storage manager instance
      def storage_manager
        @storage_manager ||= Storage::StorageManager.new
      end
    end
  end
end

