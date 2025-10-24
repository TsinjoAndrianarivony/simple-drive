# Multi-Storage Blob System

This Rails application implements a flexible blob storage system that supports multiple storage backends. The storage service is configured once and used for all blobs, but the system can handle blobs that were created with different storage services by dynamically determining the correct service from the blob's metadata.

## Supported Storage Services

1. **Local Files** (`local`) - Stores files in the local filesystem
2. **S3/MinIO** (`s3`) - Stores files in S3-compatible storage (MinIO)
3. **FTP Server** (`ftp`) - Stores files on an FTP server
4. **Database** (`database`) - Stores blob data directly in the database

## Configuration

### Setting the Storage Service

The storage service is configured once and used for all new blobs. Set it using the `STORAGE_SERVICE` environment variable:

```bash
# Choose one of: local, s3, ftp, database
STORAGE_SERVICE=local
```

**Default**: `local` (if not specified)

### Environment Variables

Configure your chosen storage service using environment variables:

#### Local Storage (Default)
```bash
STORAGE_SERVICE=local
# Files stored in: docker/upload_folder/
```

#### S3/MinIO Storage
```bash
STORAGE_SERVICE=s3
MINIO_ENDPOINT=http://localhost:9000
MINIO_ACCESS_KEY=your_access_key
MINIO_SECRET_KEY=your_secret_key
MINIO_REGION=us-east-1
MINIO_BUCKET=simple-drive-blobs
```

#### FTP Storage
```bash
STORAGE_SERVICE=ftp
FTP_HOST=your.ftp.server.com
FTP_PORT=21
FTP_USERNAME=your_username
FTP_PASSWORD=your_password
FTP_REMOTE_PATH=/blobs
```

#### Database Storage
```bash
STORAGE_SERVICE=database
# No additional configuration needed - uses the blob_data table
```

### Storage Configuration File

The `config/storage.yml` file contains detailed configuration for each storage service. You can customize settings there or rely on environment variables.

## API Usage

### Authentication

All API endpoints require Bearer token authentication:
```
Authorization: Bearer your_token_here
```

Default token: `simple_drive_secret_token_2024` (set via `AUTH_TOKEN` environment variable)

### Create Blob

**POST** `/api/v1/blobs`

Create a new blob using the configured storage service:

```json
{
  "id": "unique-blob-id",
  "data": "SGVsbG8gV29ybGQ="
}
```

**Parameters:**
- `id` (required): Unique identifier for the blob
- `data` (required): Base64 encoded data

**Response:**
```json
{
  "id": "unique-blob-id",
  "data": "SGVsbG8gV29ybGQ=",
  "size": "12",
  "storage_service": "local",
  "created_at": "2024-10-24T19:11:15Z"
}
```

### Retrieve Blob

**GET** `/api/v1/blobs/:id`

Retrieve a blob by its ID. The system automatically determines the correct storage service from the blob's metadata, even if it was created with a different storage service than currently configured.

**Response:**
```json
{
  "id": "unique-blob-id",
  "data": "SGVsbG8gV29ybGQ=",
  "size": "12",
  "storage_service": "local",
  "created_at": "2024-10-24T19:11:15Z"
}
```

**Error Responses:**
- `404 Not Found`: Blob not found
- `503 Service Unavailable`: Storage service not configured
- `500 Internal Server Error`: Storage service error

## Key Features

### Fixed Storage Service Configuration

- **Single Configuration**: Set `STORAGE_SERVICE` environment variable once
- **All New Blobs**: Use the configured storage service
- **No User Choice**: Storage service is determined by configuration, not user input

### Dynamic Storage Service Selection for Retrieval

The system automatically:
1. Determines which storage service was used when the blob was created
2. Retrieves data from the correct storage service
3. Handles errors gracefully when storage services are unavailable

### Cross-Service Error Handling

If you try to fetch a blob from a different storage service than what's currently configured, the system will:
1. Return a `503 Service Unavailable` error
2. Provide a clear error message indicating which service is needed
3. Not crash or throw unexpected errors

### Storage Service Validation

The system validates:
- Storage service names are supported
- Storage services are properly configured
- Blob data exists in the specified storage service

## Database Schema

### `blobs` table
- `id` (string, primary key): Unique blob identifier
- `size` (integer): Size of the blob data in bytes
- `storage_service` (string): Storage service used (`local`, `s3`, `ftp`, `database`)
- `created_at`, `updated_at` (timestamps)

### `blob_data` table (for database storage)
- `blob_id` (string, primary key): References the blob ID
- `data` (text): Base64 encoded blob data
- `created_at`, `updated_at` (timestamps)

## Testing

Run the test script to verify the multi-storage functionality:

```bash
ruby test_storage.rb
```

This will test:
- Storage manager initialization
- Blob creation with different storage services
- Data storage and retrieval
- Cross-service error handling
- Model methods

## Example Usage Scenarios

### Scenario 1: Fixed Storage Service Configuration
```ruby
# Set storage service via environment variable
ENV['STORAGE_SERVICE'] = 's3'

# All new blobs will use S3 storage with unified save_blob method
storage_manager = Storage::StorageManager.new
result = storage_manager.save_blob("file1", data1)

if result[:success]
  puts "Blob saved: #{result[:blob].id}"
  puts "Storage service: #{result[:blob].storage_service}"
else
  puts "Save failed: #{result[:message]}"
end

# Retrieve data - system automatically uses S3
data1_retrieved = storage_manager.retrieve_blob("file1", "s3")
```

### Scenario 2: Cross-Service Retrieval
```ruby
# Blob was created when STORAGE_SERVICE=s3
blob = Blob.find("file1")  # blob stored in S3

# Later, configuration changed to STORAGE_SERVICE=local
# System still retrieves from S3 because that's where the blob was stored
data = blob.retrieve_data  # Successfully retrieves from S3
```

### Scenario 3: Service Unavailability
```ruby
# If S3 service becomes unavailable but blob was stored there
blob = Blob.find("file1")  # blob stored in S3
blob.retrieve_data  # Will raise Storage::BlobNotFoundError or return 503 error
```

## Architecture

The system uses a layered architecture with common blob saving behavior:

1. **Storage Services** (`app/services/storage/`): Individual storage implementations with common `save_blob` behavior
2. **Storage Factory**: Creates appropriate storage service instances
3. **Storage Manager**: Manages configurations and provides unified interface
4. **Blob Model**: Database model with storage service integration
5. **Blobs Controller**: Simplified API endpoints using unified storage operations

### Common Blob Saving Behavior

All storage services inherit a common `save_blob` method from `BaseStorageService` that handles:
- Database record creation
- Data storage in the appropriate service
- Error handling and cleanup
- Consistent response format

This design ensures:
- Easy addition of new storage services
- Clean separation of concerns
- Robust error handling
- Configuration flexibility
- Consistent blob saving behavior across all storage types
