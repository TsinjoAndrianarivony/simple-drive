module Storage
  module Error
    # Single exception class for all storage-related errors
    # Different error types are distinguished by the message content
    class StorageError < StandardError
      attr_reader :error_type, :status_code, :error_message

      # Initialize with error type, message, and HTTP status code
      # @param error_type [Symbol] Type of error (:validation, :not_found, :storage, :service_unavailable, :retrieval)
      # @param message [String] Human-readable error message
      # @param status_code [Symbol] HTTP status code (:unprocessable_entity, :not_found, :internal_server_error, :service_unavailable)
      def initialize(error_type, message, status_code = :internal_server_error)
        @error_type = error_type
        @status_code = status_code
        @error_message = case error_type
                         when :validation
                           "Validation failed"
                         when :not_found
                           "Not found"
                         when :storage
                           "Storage failed"
                         when :service_unavailable
                           "Service unavailable"
                         when :retrieval
                           "Internal error"
                         else
                           "Storage error"
                         end
        super(message)
      end

      # Create validation error
      def self.validation_error(message)
        new(:validation, message, :unprocessable_entity)
      end

      # Create not found error
      def self.not_found_error(message)
        new(:not_found, message, :not_found)
      end

      # Create storage error
      def self.storage_error(message)
        new(:storage, message, :internal_server_error)
      end

      # Create service unavailable error
      def self.service_unavailable_error(message)
        new(:service_unavailable, message, :service_unavailable)
      end

      # Create retrieval error
      def self.retrieval_error(message)
        new(:retrieval, message, :internal_server_error)
      end
    end
  end
end
