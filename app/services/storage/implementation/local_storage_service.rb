module Storage
  module Implementation
    # Local file storage service implementation
    # Stores blob data as files in the configured local directory
    class LocalStorageService < Storage::BaseStorageService
      def initialize(config = {})
        @root_path = config[:root_path] || Rails.root.join("docker", "upload_folder")
        @root_path = Pathname.new(@root_path)
        ensure_directory_exists
      end

      # Store blob data as a local file
      # @param blob_id [String] Unique identifier for the blob
      # @param data [String] Base64 encoded data to store
      # @raise [Storage::Error::StorageError] When file storage fails
      def store_blob(blob_id, data)
        # Validate inputs
        if blob_id.blank?
          raise Storage::Error::StorageError.validation_error("Blob ID cannot be blank")
        end

        if data.blank?
          raise Storage::Error::StorageError.validation_error("Data cannot be blank")
        end

        file_path = file_path_for(blob_id)
        binary_data = decode_data(data)

        File.open(file_path, "wb") do |file|
          file.write(binary_data)
        end
      rescue => e
        Rails.logger.error "Failed to store blob #{blob_id}: #{e.message}"
        raise Storage::Error::StorageError.storage_error("Failed to store blob #{blob_id} in local storage: #{e.message}")
      end

      # Retrieve blob data from local file
      # @param blob_id [String] Unique identifier for the blob
      # @return [String] Base64 encoded data
      # @raise [Storage::Error::StorageError] When file doesn't exist or read fails
      def retrieve(blob_id)
        file_path = file_path_for(blob_id)

        unless File.exist?(file_path)
          raise Storage::Error::StorageError.not_found_error("Blob #{blob_id} not found in local storage")
        end

        binary_data = File.read(file_path)
        encode_data(binary_data)
      rescue Storage::Error::StorageError
        raise # Re-raise storage errors as-is
      rescue => e
        Rails.logger.error "Failed to retrieve blob #{blob_id}: #{e.message}"
        raise Storage::Error::StorageError.retrieval_error("Failed to retrieve blob #{blob_id} from local storage: #{e.message}")
      end

      # Get the storage service name
      # @return [String] Name of the storage service
      def service_name
        "local"
      end

      # Check if blob exists in local storage
      # @param blob_id [String] Unique identifier for the blob
      # @return [Boolean] Whether blob exists
      def blob_exists?(blob_id)
        file_path = file_path_for(blob_id)
        File.exist?(file_path)
      rescue => e
        Rails.logger.error "Failed to check blob existence for #{blob_id}: #{e.message}"
        false
      end

      # Delete blob from local storage
      # @param blob_id [String] Unique identifier for the blob
      # @return [Boolean] Success status
      def delete_blob(blob_id)
        file_path = file_path_for(blob_id)

        unless File.exist?(file_path)
          return false
        end

        File.delete(file_path)
        true
      rescue => e
        Rails.logger.error "Failed to delete blob #{blob_id}: #{e.message}"
        false
      end

      private

      # Generate file path for blob
      # @param blob_id [String] Unique identifier for the blob
      # @return [Pathname] Full file path
      def file_path_for(blob_id)
        @root_path.join("#{blob_id}.blob")
      end

      # Ensure storage directory exists
      def ensure_directory_exists
        FileUtils.mkdir_p(@root_path) unless @root_path.exist?
      end
    end
  end
end
