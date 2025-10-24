# Custom exception for data retrieval errors
module Storage
  class DataRetrievalError < StorageError
    def initialize(blob_id, service_name, message = nil)
      message ||= "Failed to retrieve blob #{blob_id} data from #{service_name} storage"
      super(message)
    end
  end
end
