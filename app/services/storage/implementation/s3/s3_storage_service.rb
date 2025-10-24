module Storage
  module Implementation
    module S3
      # S3/MinIO storage service implementation using custom HttpClient
      # Stores blob data in S3-compatible storage (MinIO)
      class S3StorageService < Storage::BaseStorageService
        def initialize(config = {})
          # Require the custom HttpClient
          require_relative "s3_custom_client"
          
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
        rescue => e
          if e.message.include?("404") || e.message.include?("NoSuchKey")
            raise Storage::Error::StorageError.not_found_error("Blob #{blob_id} not found in S3 storage")
          end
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
        rescue => e
          if e.message.include?("404") || e.message.include?("NotFound")
            false
          else
            Rails.logger.error "Failed to check blob existence for #{blob_id}: #{e.message}"
            false
          end
        end

        # Delete blob from S3
        # @param blob_id [String] Unique identifier for the blob
        # @return [Boolean] Success status
        def delete_blob(blob_id)
          key = blob_key_for(blob_id)
          @s3_client.delete_object(bucket: @bucket, key: key)
          true
        rescue => e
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

        # Initialize S3 client with custom HttpClient
        def initialize_s3_client
          @s3_client = ::S3::HttpClient.new(
            access_key_id: @access_key_id,
            secret_access_key: @secret_access_key,
            region: @region,
            endpoint: @endpoint,
            force_path_style: true
          )

          # Only ensure bucket exists if we have valid configuration and not in test environment
          if s3_configured? && !Rails.env.test?
            ensure_bucket_exists
          end
        rescue => e
          Rails.logger.error "Failed to initialize S3 client: #{e.message}"
          raise
        end

        # Check if S3 is properly configured
        def s3_configured?
          @access_key_id.present? && 
          @secret_access_key.present? && 
          @endpoint.present?
        end

        # Ensure bucket exists, create if it doesn't
        def ensure_bucket_exists
          @s3_client.head_bucket(bucket: @bucket)
        rescue => e
          if e.message.include?("404") || e.message.include?("NotFound")
            @s3_client.create_bucket(bucket: @bucket)
            Rails.logger.info "Created S3 bucket: #{@bucket}"
          else
            Rails.logger.error "Failed to ensure bucket exists: #{e.message}"
            raise
          end
        end
      end
    end
  end
end
