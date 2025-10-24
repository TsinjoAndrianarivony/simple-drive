module Api
  module V1
    # Blobs controller for storing and retrieving binary data
    class BlobsController < ApplicationController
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
    end
  end
end
