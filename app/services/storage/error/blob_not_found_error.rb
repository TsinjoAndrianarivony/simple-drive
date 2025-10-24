# Custom exception for blob not found errors
module Storage
  class BlobNotFoundError < StorageError
    def initialize(blob_id, message = nil)
      message ||= "Blob #{blob_id} not found"
      super(message)
    end
  end
end
