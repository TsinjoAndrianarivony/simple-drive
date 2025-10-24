module Storage
  module Implementation
    # S3/MinIO storage service implementation
    # Stores blob data in S3-compatible storage (MinIO)
    class S3StorageService < Storage::BaseStorageService
      def initialize(config = {})
        @access_key_id = config[:access_key_id] || ENV["MINIO_ACCESS_KEY"]
        @secret_access_key = config[:secret_access_key] || ENV["MINIO_SECRET_KEY"]
        @region = config[:region] || ENV["MINIO_REGION"] || "us-east-1"
        @bucket = config[:bucket] || ENV["MINIO_BUCKET"] || "simple-drive-blobs"
        @endpoint = config[:endpoint] || ENV["MINIO_ENDPOINT"]

        initialize_s3_client
      end

      # Store blob data in S3/MinIO
      # @param blob_id [String] Unique identifier for the blob
      # @param data [String] Base64 encoded data to store
      # @raise [Storage::Error::StorageError] When S3 storage fails
      def store_blob(blob_id, data)
        # Validate inputs
        if blob_id.blank?
          raise Storage::Error::StorageError.validation_error("Blob ID cannot be blank")
        end

        if data.blank?
          raise Storage::Error::StorageError.validation_error("Data cannot be blank")
        end

        binary_data = decode_data(data)

        @s3_client.put_object(
          bucket: @bucket,
          key: blob_key_for(blob_id),
          body: binary_data,
          content_type: "application/octet-stream"
        )
      rescue => e
        Rails.logger.error "Failed to store blob #{blob_id} in S3: #{e.message}"
        raise Storage::Error::StorageError.storage_error("Failed to store blob #{blob_id} in S3 storage: #{e.message}")
      end

      # Retrieve blob data from S3/MinIO
      # @param blob_id [String] Unique identifier for the blob
      # @return [String] Base64 encoded data
      # @raise [Storage::Error::StorageError] When blob is not found in S3 or retrieval fails
      def retrieve(blob_id)
        response = @s3_client.get_object(
          bucket: @bucket,
          key: blob_key_for(blob_id)
        )

        binary_data = response.body.read
        encode_data(binary_data)
      rescue Aws::S3::Errors::NoSuchKey
        raise Storage::Error::StorageError.not_found_error("Blob #{blob_id} not found in S3 storage")
      rescue Storage::Error::StorageError
        raise # Re-raise storage errors as-is
      rescue => e
        Rails.logger.error "Failed to retrieve blob #{blob_id} from S3: #{e.message}"
        raise Storage::Error::StorageError.retrieval_error("Failed to retrieve blob #{blob_id} from S3 storage: #{e.message}")
      end

      # Get the storage service name
      # @return [String] Name of the storage service
      def service_name
        "s3"
      end

      # Check if blob exists in S3
      # @param blob_id [String] Unique identifier for the blob
      # @return [Boolean] Whether blob exists
      def blob_exists?(blob_id)
        key = blob_key_for(blob_id)
        @s3_client.head_object(bucket: @bucket, key: key)
        true
      rescue Aws::S3::Errors::NotFound
        false
      rescue => e
        Rails.logger.error "Failed to check blob existence for #{blob_id}: #{e.message}"
        false
      end

      # Delete blob from S3
      # @param blob_id [String] Unique identifier for the blob
      # @return [Boolean] Success status
      def delete_blob(blob_id)
        key = blob_key_for(blob_id)
        @s3_client.delete_object(bucket: @bucket, key: key)
        true
      rescue => e
        p e
        Rails.logger.error "Failed to delete blob #{blob_id}: #{e.message}"
        false
      end

      private

      # Generate S3 key for blob
      # @param blob_id [String] Unique identifier for the blob
      # @return [String] S3 object key
      def blob_key_for(blob_id)
        "blobs/#{blob_id}"
      end

      # Initialize S3 client with MinIO configuration
      def initialize_s3_client
        require "aws-sdk-s3"

        s3_config = {
          access_key_id: @access_key_id,
          secret_access_key: @secret_access_key,
          region: @region
        }

        # Add custom endpoint for MinIO
        if @endpoint.present?
          s3_config[:endpoint] = @endpoint
          s3_config[:force_path_style] = true
        end

        @s3_client = Aws::S3::Client.new(s3_config)

        # Ensure bucket exists
        ensure_bucket_exists
      rescue => e
        Rails.logger.error "Failed to initialize S3 client: #{e.message}"
        raise
      end

      # Ensure bucket exists, create if it doesn't
      def ensure_bucket_exists
        @s3_client.head_bucket(bucket: @bucket)
      rescue Aws::S3::Errors::NotFound
        @s3_client.create_bucket(bucket: @bucket)
        Rails.logger.info "Created S3 bucket: #{@bucket}"
      rescue => e
        Rails.logger.error "Failed to ensure bucket exists: #{e.message}"
        raise
      end
    end
  end
end
