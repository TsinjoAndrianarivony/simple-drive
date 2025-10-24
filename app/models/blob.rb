class Blob < ApplicationRecord
  # Validations
  validates :id, presence: true, uniqueness: true
  validates :size, presence: true, numericality: { greater_than: 0 }
  validates :storage_service, presence: true, inclusion: { in: %w[local s3 ftp database] }

  # Scopes for common queries
  scope :by_storage_service, ->(service) { where(storage_service: service) }
  scope :recent, -> { order(created_at: :desc) }

  # Instance methods for size formatting
  def size_in_bytes
    size
  end

  def size_in_kb
    (size / 1024.0).round(2)
  end

  def size_in_mb
    (size / (1024.0 * 1024.0)).round(2)
  end

  def formatted_size
    if size < 1024
      "#{size} bytes"
    elsif size < 1024 * 1024
      "#{size_in_kb} KB"
    else
      "#{size_in_mb} MB"
    end
  end

  # Storage service management methods
  # Retrieve blob data from the appropriate storage service
  # @return [String] Base64 encoded data
  def retrieve_data
    storage_manager.retrieve_blob(id, storage_service)
  end


  # Get storage service display name
  # @return [String] Human-readable storage service name
  def storage_service_display_name
    case storage_service
    when "s3"
      "S3/MinIO"
    when "ftp"
      "FTP Server"
    when "database"
      "Database"
    when "local"
      "Local Files"
    else
      storage_service.humanize
    end
  end

  # Check if storage service is available
  # @return [Boolean] Whether the storage service is configured and available
  def storage_service_available?
    storage_manager.configured_services.include?(storage_service.to_sym)
  end

  private

  # Get storage manager instance
  # @return [Storage::StorageManager] Storage manager instance
  def storage_manager
    @storage_manager ||= Storage::StorageManager.new
  end
end
