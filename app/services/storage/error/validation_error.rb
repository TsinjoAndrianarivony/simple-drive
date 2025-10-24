# Custom exception for validation errors
module Storage
  class ValidationError < StorageError
    def initialize(errors, message = nil)
      message ||= "Validation failed: #{errors.join(', ')}"
      super(message)
    end
  end
end
