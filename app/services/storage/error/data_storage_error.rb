# Custom exception for data storage errors
module Storage
  class DataStorageError < StorageError
    def initialize(blob_id, service_name, message = nil)
      message ||= "Failed to store blob #{blob_id} data in #{service_name} storage"
      super(message)
    end
  end
end
