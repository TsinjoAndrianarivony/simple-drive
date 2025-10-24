# Storage configuration initializer
# Sets up default storage service and other storage-related configurations

Rails.application.configure do
  # Set default storage service
  # Priority: ENV['STORAGE_SERVICE'] > config.storage_service > 'local'
  # Available options: 'local', 's3', 'ftp', 'database'
  config.storage_service = ENV.fetch("STORAGE_SERVICE", "local")

  # Storage service configurations
  config.storage_configurations = {
    # Local storage configuration
    local: {
      root_path: Rails.root.join("docker", "upload_folder").to_s
    },

    # S3/MinIO configuration
    s3: {
      access_key_id: ENV["MINIO_ACCESS_KEY"],
      secret_access_key: ENV["MINIO_SECRET_KEY"],
      region: ENV["MINIO_REGION"] || "us-east-1",
      bucket: ENV["MINIO_BUCKET"] || "simple-drive-blobs",
      endpoint: ENV["MINIO_ENDPOINT"]
    },

    # FTP configuration
    ftp: {
      host: ENV["FTP_HOST"],
      port: ENV["FTP_PORT"]&.to_i || 21,
      username: ENV["FTP_USERNAME"],
      password: ENV["FTP_PASSWORD"],
      remote_path: ENV["FTP_REMOTE_PATH"] || "/blobs"
     },

     # Database storage configuration
     database: {
       # No specific configuration needed - uses ActiveRecord directly
     }
  }
end
