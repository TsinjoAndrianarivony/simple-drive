# Base class for all storage services
# Provides common interface for storing and retrieving blob data
class Storage::BaseStorageService
  # Abstract method to store blob data (override in each implementation)
  # Should raise exceptions on failure
  # @param blob_id [String] Unique identifier for the blob
  # @param data [String] Base64 encoded data to store
  # @raise [Storage::Error::StorageError] When data storage fails
  def store_blob(blob_id, data)
    raise NotImplementedError, "Subclasses must implement #store_blob method"
  end

  # Abstract method to retrieve blob data (override in each implementation)
  # Should raise exceptions on failure
  # @param blob_id [String] Unique identifier for the blob
  # @return [String] Base64 encoded data
  # @raise [Storage::Error::StorageError] When blob data is not found or retrieval fails
  def retrieve(blob_id)
    raise NotImplementedError, "Subclasses must implement #retrieve method"
  end

  # Abstract method to delete blob data (override in each implementation)
  # Should return true on success, false on failure
  # @param blob_id [String] Unique identifier for the blob
  # @return [Boolean] Success status
  def delete_blob(blob_id)
    raise NotImplementedError, "Subclasses must implement #delete_blob method"
  end

  # Abstract method to get the storage service name (override in each implementation)
  # @return [String] Name of the storage service
  def service_name
    raise NotImplementedError, "Subclasses must implement #service_name method"
  end

  protected

  # Helper method to decode base64 data
  # @param data [String] Base64 encoded data
  # @return [String] Decoded binary data
  def decode_data(data)
    Base64.decode64(data)
  end

  # Helper method to encode data to base64
  # @param data [String] Binary data
  # @return [String] Base64 encoded data
  def encode_data(data)
    Base64.strict_encode64(data)
  end
end
