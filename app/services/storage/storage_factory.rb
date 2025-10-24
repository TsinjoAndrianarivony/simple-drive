# Factory class for creating storage service instances
# Dynamically instantiates the correct storage service based on configuration
class Storage::StorageFactory
  # Storage service mappings
  STORAGE_SERVICES = {
    "local" => Storage::Implementation::LocalStorageService,
    "s3" => Storage::Implementation::S3::S3StorageService,
    "ftp" => Storage::Implementation::FtpStorageService,
    "database" => Storage::Implementation::DatabaseStorageService
  }.freeze

  # Create storage service instance based on service name
  # @param service_name [String] Name of the storage service
  # @param config [Hash] Configuration options for the service
  # @return [Storage::BaseStorageService] Storage service instance
  def self.create_service(service_name, config = {})
    service_class = STORAGE_SERVICES[service_name.to_s.downcase]

    if service_class.nil?
      raise ArgumentError, "Unknown storage service: #{service_name}. Available services: #{STORAGE_SERVICES.keys.join(', ')}"
    end

    service_class.new(config)
  end

  # Get all available storage service names
  # @return [Array<String>] List of available service names
  def self.available_services
    STORAGE_SERVICES.keys
  end

  # Check if a storage service is supported
  # @param service_name [String] Name of the storage service
  # @return [Boolean] Whether the service is supported
  def self.supported_service?(service_name)
    STORAGE_SERVICES.key?(service_name.to_s.downcase)
  end
end
