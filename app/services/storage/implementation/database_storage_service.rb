module Storage
  module Implementation
    # Database storage service implementation
    # Stores blob data directly in database table using ActiveRecord
    class DatabaseStorageService < Storage::BaseStorageService
      def initialize(config = {})
        @config = config
      end

      # Store blob data in database
      # @param blob_id [String] Unique identifier for the blob
      # @param data [String] Base64 encoded data to store
      # @raise [Storage::Error::StorageError] When database storage fails
      def store_blob(blob_id, data)
        # Validate inputs
        if blob_id.blank?
          raise Storage::Error::StorageError.validation_error("Blob ID cannot be blank")
        end

        if data.blank?
          raise Storage::Error::StorageError.validation_error("Data cannot be blank")
        end

        # Convert base64 data to binary for storage
        binary_data = decode_data(data)

        # Use find_or_initialize_by to handle both create and update
        blob_data = BlobData.find_or_initialize_by(blob_id: blob_id)
        blob_data.data = binary_data

        unless blob_data.save
          raise Storage::Error::StorageError.storage_error("Failed to store blob #{blob_id} in database storage: #{blob_data.errors.full_messages.join(', ')}")
        end
      rescue ActiveRecord::RecordInvalid => e
        Rails.logger.error "Failed to store blob #{blob_id} in database: #{e.message}"
        raise Storage::Error::StorageError.storage_error("Failed to store blob #{blob_id} in database storage: #{e.message}")
      rescue => e
        Rails.logger.error "Failed to store blob #{blob_id} in database: #{e.message}"
        raise Storage::Error::StorageError.storage_error("Failed to store blob #{blob_id} in database storage: #{e.message}")
      end

      # Retrieve blob data from database
      # @param blob_id [String] Unique identifier for the blob
      # @return [String] Base64 encoded data
      # @raise [Storage::Error::StorageError] When blob data is not found or query fails
      def retrieve(blob_id)
        blob_data = BlobData.find_by(blob_id: blob_id)

        if blob_data.nil?
          raise Storage::Error::StorageError.not_found_error("Blob #{blob_id} not found in database storage")
        end

        # Convert binary data back to base64 for consistency with other storage services
        encode_data(blob_data.data)
      rescue Storage::Error::StorageError
        raise # Re-raise storage errors as-is
      rescue => e
        Rails.logger.error "Failed to retrieve blob #{blob_id} from database: #{e.message}"
        raise Storage::Error::StorageError.retrieval_error("Failed to retrieve blob #{blob_id} from database storage: #{e.message}")
      end

      # Check if blob exists in database
      # @param blob_id [String] Unique identifier for the blob
      # @return [Boolean] Whether blob exists
      def blob_exists?(blob_id)
        BlobData.exists?(blob_id: blob_id)
      rescue => e
        Rails.logger.error "Failed to check blob existence for #{blob_id}: #{e.message}"
        false
      end

      # Delete blob from database
      # @param blob_id [String] Unique identifier for the blob
      # @return [Boolean] Success status
      def delete_blob(blob_id)
        blob_data = BlobData.find_by(blob_id: blob_id)
        return false if blob_data.nil?

        blob_data.destroy!
        true
      rescue => e
        Rails.logger.error "Failed to delete blob #{blob_id} from database: #{e.message}"
        false
      end

      # Get the storage service name
      # @return [String] Name of the storage service
      def service_name
        "database"
      end
    end
  end
end
