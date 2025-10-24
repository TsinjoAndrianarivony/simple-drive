module Api
  module V1
    # Blobs controller for storing and retrieving binary data
    class BlobsController < SecureApiController
      # POST /api/v1/blobs
      # Creates a new blob with provided id and base64 encoded data
      def create
        # Extract parameters from request body
        blob_params = params.permit(:id, :data)

        # Validate required parameters
        if blob_params[:id].blank? || blob_params[:data].blank?
          return render json: {
            error: "Bad request",
            message: "Both id and data are required"
          }, status: :bad_request
        end

        # Save blob using the configured storage service
        blob = storage_manager.save_blob(blob_params[:id], blob_params[:data])

        render json: {
          id: blob.id,
          data: blob_params[:data],
          size: blob.size.to_s,
          storage_service: blob.storage_service,
          created_at: blob.created_at.iso8601
        }, status: :created
      end

      # GET /api/v1/blobs/:id
      # Retrieves a blob by id from the appropriate storage service
      def show
        # Extract id from URL parameters
        blob_id = params[:id]

        # Get blob using the appropriate storage service
        result = storage_manager.get_blob(blob_id)

        render json: {
          id: result[:blob].id,
          data: result[:data],
          size: result[:blob].size.to_s,
          storage_service: result[:blob].storage_service,
          created_at: result[:blob].created_at.iso8601
        }, status: :ok
      end
    end
  end
end
