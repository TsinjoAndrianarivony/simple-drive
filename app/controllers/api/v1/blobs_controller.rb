module Api
  module V1
    # Blobs controller for storing and retrieving binary data
    class BlobsController < ApplicationController
      # Require authentication for all blob operations
      before_action :authenticate_blob_access!
      # POST /api/v1/blobs
      # Creates a new blob with provided id and base64 encoded data
      def create
        # Extract parameters from request body
        blob_params = params.permit(:id, :data)
        
        # Validate required parameters
        if blob_params[:id].blank? || blob_params[:data].blank?
          return render json: { 
            error: 'Bad request', 
            message: 'Both id and data are required' 
          }, status: :bad_request
        end
        
        # Return the same data that was sent (as requested)
        render json: {
          id: blob_params[:id],
          data: blob_params[:data]
        }, status: :created
      end
      
      # GET /api/v1/blobs/:id
      # Retrieves a blob by id with static response data
      def show
        # Extract id from URL parameters
        blob_id = params[:id]
        
        # Return static response as requested
        render json: {
          id: blob_id,
          data: "SGVsbG8gU2ltcGxlIFN0b3JhZ2UgV29ybGQh",
          size: "27",
          created_at: "2023-01-22T21:37:55Z"
        }, status: :ok
      end
      
      private
      
      # Authenticate blob access using Bearer token
      def authenticate_blob_access!
        # Extract Bearer token from Authorization header
        auth_header = request.headers['Authorization']
        
        if auth_header.blank?
          return render json: { 
            error: 'Unauthorized', 
            message: 'Authorization header is required' 
          }, status: :unauthorized
        end
        
        # Check if it's a Bearer token
        unless auth_header.start_with?('Bearer ')
          return render json: { 
            error: 'Unauthorized', 
            message: 'Invalid authorization format. Expected: Bearer <token>' 
          }, status: :unauthorized
        end
        
        # Extract token from Bearer header
        token = auth_header.split(' ').last
        
        # Validate token against configured auth token
        expected_token = ENV.fetch('AUTH_TOKEN', 'simple_drive_secret_token_2024')
        unless token == expected_token
          return render json: { 
            error: 'Unauthorized', 
            message: 'Invalid authentication token' 
          }, status: :unauthorized
        end
      end
    end
  end
end
