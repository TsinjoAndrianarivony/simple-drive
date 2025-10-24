# Custom exception for service unavailable errors
module Storage
  class ServiceUnavailableError < StorageError
    def initialize(service_name, message = nil)
      message ||= "Storage service '#{service_name}' is not configured or available"
      super(message)
    end
  end
end
