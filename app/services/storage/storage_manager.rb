# Storage manager for handling multiple storage services
# Provides unified interface for blob operations across different storage services
class Storage::StorageManager
  def initialize
    @configurations = load_storage_configurations
  end

  # Save blob using the configured storage service
  # This method handles both database record creation and data storage
  # @param blob_id [String] Unique identifier for the blob
  # @param data [String] Base64 encoded data to store
  # @return [Blob] The created blob record
  # @raise [Storage::Error::StorageError] When blob validation or storage fails
  def save_blob(blob_id, data)
    # Validate inputs
    if blob_id.blank?
      raise Storage::Error::StorageError.validation_error("Blob ID cannot be blank")
    end

    if data.blank?
      raise Storage::Error::StorageError.validation_error("Data cannot be blank")
    end

    storage_service_name = storage_service
    service = get_storage_service(storage_service_name)

    # Calculate size from base64 data
    data_size = Base64.decode64(data).bytesize

    # Create blob record in database
    blob = Blob.new(
      id: blob_id,
      size: data_size,
      storage_service: storage_service_name
    )

    unless blob.save
      raise Storage::Error::StorageError.validation_error(blob.errors.full_messages.join(", "))
    end

    # Store the actual data using the specific storage implementation
    begin
      service.store_blob(blob_id, data)
    rescue => e
      # If storage fails, clean up the database record
      blob.destroy
      raise Storage::Error::StorageError.storage_error("Failed to store blob data in #{storage_service_name} storage: #{e.message}")
    end

    blob
  end

  # Get blob using the appropriate storage service
  # @param blob_id [String] Unique identifier for the blob
  # @return [Hash] Hash containing blob record and data
  # @raise [Storage::Error::StorageError] When blob is not found, service unavailable, or retrieval fails
  def get_blob(blob_id)
    # Find blob in database first to determine storage service
    blob = Blob.find_by(id: blob_id)

    if blob.nil?
      raise Storage::Error::StorageError.not_found_error("Blob #{blob_id} not found")
    end

    # Check if the storage service is available
    unless blob.storage_service_available?
      raise Storage::Error::StorageError.service_unavailable_error("Storage service '#{blob.storage_service}' is not configured or available")
    end

    # Get the appropriate storage service
    service = get_storage_service(blob.storage_service)

    # Retrieve data from the storage service
    begin
      blob_data = service.retrieve(blob_id)
    rescue Storage::Error::StorageError
      raise # Re-raise storage errors as-is
    rescue => e
      raise Storage::Error::StorageError.retrieval_error("Failed to retrieve blob data from #{blob.storage_service} storage: #{e.message}")
    end

    {
      blob: blob,
      data: blob_data
    }
  end

  # Get the storage service from configuration
  # @return [String] Storage service name
  def storage_service
    # Check environment variable first, then Rails config, then fallback to 'local'
    ENV.fetch("STORAGE_SERVICE", Rails.application.config.storage_service || "local")
  end

  # Get all configured storage services
  # @return [Array<String>] List of configured storage service names
  def configured_services
    @configurations.keys
  end

  private

  # Get storage service instance with caching
  # @param storage_service [String] Name of the storage service
  # @return [Storage::BaseStorageService] Storage service instance
  def get_storage_service(storage_service)
    @service_cache ||= {}

    unless @service_cache[storage_service]
      config = @configurations[storage_service.to_sym]

      unless @configurations.key?(storage_service.to_sym)
        raise ArgumentError, "Storage service '#{storage_service}' is not configured"
      end

      @service_cache[storage_service] = Storage::StorageFactory.create_service(storage_service, config)
    end

    @service_cache[storage_service]
  end

  # Load storage configurations from Rails configuration
  # @return [Hash] Storage service configurations
  def load_storage_configurations
    configs = {}

    # Load from storage.yml
    begin
      storage_config = Rails.application.config_for(:storage)
      if storage_config
        storage_config.each do |service_name, service_config|
          next if service_name == "test" # Skip test configuration
          configs[service_name] = service_config.symbolize_keys
        end
      end
    rescue => e
      Rails.logger.warn "Failed to load storage.yml configuration: #{e.message}"
    end

    # Fallback to Rails config if storage.yml is not available
    if configs.empty? && Rails.application.config.respond_to?(:storage_configurations)
      configs = Rails.application.config.storage_configurations.dup
    end

    configs
  end
end
