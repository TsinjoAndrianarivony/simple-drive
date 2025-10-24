# Custom exceptions for storage operations
module Storage
  # Base exception for all storage-related errors
  class StorageError < StandardError
    def initialize(message = "Storage operation failed")
      super(message)
    end
  end

  # Raised when blob is not found
  class BlobNotFoundError < StorageError
    def initialize(blob_id, message = nil)
      message ||= "Blob #{blob_id} not found"
      super(message)
    end
  end

  # Raised when storage service is not available
  class ServiceUnavailableError < StorageError
    def initialize(service_name, message = nil)
      message ||= "Storage service '#{service_name}' is not configured or available"
      super(message)
    end
  end

  # Raised when blob validation fails
  class ValidationError < StorageError
    def initialize(errors, message = nil)
      message ||= "Validation failed: #{errors.join(', ')}"
      super(message)
    end
  end

  # Raised when data storage fails
  class DataStorageError < StorageError
    def initialize(blob_id, service_name, message = nil)
      message ||= "Failed to store blob #{blob_id} data in #{service_name} storage"
      super(message)
    end
  end

  # Raised when data retrieval fails
  class DataRetrievalError < StorageError
    def initialize(blob_id, service_name, message = nil)
      message ||= "Failed to retrieve blob #{blob_id} data from #{service_name} storage"
      super(message)
    end
  end
end
