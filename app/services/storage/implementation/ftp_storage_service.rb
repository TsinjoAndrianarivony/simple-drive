module Storage
  module Implementation
    # FTP storage service implementation
    # Stores blob data on FTP server
    class FtpStorageService < Storage::BaseStorageService
      def initialize(config = {})
        @host = config[:host] || ENV["FTP_HOST"]
        @port = config[:port] || ENV["FTP_PORT"] || 21
        @username = config[:username] || ENV["FTP_USERNAME"]
        @password = config[:password] || ENV["FTP_PASSWORD"]
        @remote_path = config[:remote_path] || ENV["FTP_REMOTE_PATH"] || "/blobs"
        @passive = config[:passive] != false # Default to passive mode
      end

      # Store blob data on FTP server
      # @param blob_id [String] Unique identifier for the blob
      # @param data [String] Base64 encoded data to store
      # @raise [Storage::Error::StorageError] When FTP storage fails
      def store_blob(blob_id, data)
        # Validate inputs
        if blob_id.blank?
          raise Storage::Error::StorageError.validation_error("Blob ID cannot be blank")
        end

        if data.blank?
          raise Storage::Error::StorageError.validation_error("Data cannot be blank")
        end

        binary_data = decode_data(data)

        ftp_connection do |ftp|
          ensure_remote_directory_exists(ftp)

          # Create a temporary file for the binary data
          temp_file = Tempfile.new("blob_#{blob_id}")
          temp_file.binmode
          begin
            temp_file.write(binary_data)
            temp_file.rewind

            ftp.putbinaryfile(temp_file.path, remote_file_path_for(blob_id))
          ensure
            temp_file.close
            temp_file.unlink
          end
        end
      rescue => e
        Rails.logger.error "Failed to store blob #{blob_id} on FTP: #{e.message}"
        raise Storage::Error::StorageError.storage_error("Failed to store blob #{blob_id} on FTP server: #{e.message}")
      end

      # Retrieve blob data from FTP server
      # @param blob_id [String] Unique identifier for the blob
      # @return [String] Base64 encoded data
      # @raise [Storage::Error::StorageError] When blob is not found on FTP or retrieval fails
      def retrieve(blob_id)
        binary_data = nil

        ftp_connection do |ftp|
          # Check if file exists
          begin
            ftp.size(remote_file_path_for(blob_id))
          rescue Net::FTPPermError
            raise Storage::Error::StorageError.not_found_error("Blob #{blob_id} not found on FTP server")
          end

          # Download file content
          binary_data = ftp.getbinaryfile(remote_file_path_for(blob_id), nil)
        end

        encode_data(binary_data)
      rescue Storage::Error::StorageError
        raise # Re-raise storage errors as-is
      rescue => e
        Rails.logger.error "Failed to retrieve blob #{blob_id} from FTP: #{e.message}"
        raise Storage::Error::StorageError.retrieval_error("Failed to retrieve blob #{blob_id} from FTP server: #{e.message}")
      end

      # Get the storage service name
      # @return [String] Name of the storage service
      def service_name
        "ftp"
      end

      # Check if blob exists on FTP server
      # @param blob_id [String] Unique identifier for the blob
      # @return [Boolean] Whether blob exists
      def blob_exists?(blob_id)
        ftp_connection do |ftp|
          ensure_remote_directory_exists(ftp)

          begin
            ftp.size(remote_file_path_for(blob_id))
            true
          rescue Net::FTPPermError, Net::FTPTempError
            false
          end
        end
      rescue => e
        Rails.logger.error "Failed to check blob existence for #{blob_id}: #{e.message}"
        false
      end

      # Delete blob from FTP server
      # @param blob_id [String] Unique identifier for the blob
      # @return [Boolean] Success status
      def delete_blob(blob_id)
        ftp_connection do |ftp|
          ensure_remote_directory_exists(ftp)

          begin
            ftp.delete(remote_file_path_for(blob_id))
            true
          rescue Net::FTPPermError, Net::FTPTempError
            false
          end
        end
      rescue => e
        Rails.logger.error "Failed to delete blob #{blob_id}: #{e.message}"
        false
      end

      private

      # Generate remote file path for blob
      # @param blob_id [String] Unique identifier for the blob
      # @return [String] Remote file path
      def remote_file_path_for(blob_id)
        "#{@remote_path}/#{blob_id}.blob"
      end

      # Establish FTP connection and yield to block
      def ftp_connection
        require "net/ftp"

        ftp = Net::FTP.new
        ftp.connect(@host, @port)
        ftp.login(@username, @password)
        ftp.passive = @passive

        yield(ftp)
      ensure
        ftp&.close
      end

      # Ensure remote directory exists on FTP server
      # @param ftp [Net::FTP] FTP connection
      def ensure_remote_directory_exists(ftp)
        # Change to root directory first
        ftp.chdir("/")

        # Create directory path if it doesn't exist
        path_parts = @remote_path.split("/").reject(&:empty?)
        path_parts.each do |part|
          begin
            ftp.mkdir(part)
          rescue Net::FTPPermError
            # Directory might already exist, ignore error
          end
          ftp.chdir(part)
        end
      end
    end
  end
end
