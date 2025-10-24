# Simple Drive - Multi-Storage Blob System

A Rails 8.0 API application that provides a flexible blob storage system supporting multiple storage backends. This project demonstrates enterprise-level architecture patterns for handling file storage across different services while maintaining data consistency and providing a unified API interface.

## 🎯 Project Goal

The primary goal of this project is to create a **production-ready blob storage system** that can:

1. **Store binary data** (files, images, documents) across multiple storage services
2. **Provide a unified API** regardless of the underlying storage mechanism
3. **Handle storage service failures gracefully** with proper error handling
4. **Support dynamic storage service selection** for data retrieval
5. **Maintain data integrity** across all storage operations
6. **Scale horizontally** by adding new storage services without code changes

## 🚀 Key Features

### Multi-Storage Architecture
- **4 Storage Services**: Local files, S3/MinIO, FTP servers, and database storage
- **Unified Interface**: Single API works with any storage backend
- **Dynamic Service Selection**: Automatically retrieves data from the correct storage service
- **Service Validation**: Validates storage services are properly configured

### Enterprise-Grade Error Handling
- **Custom Exception Hierarchy**: Structured error handling with specific error types
- **Graceful Degradation**: Handles service unavailability without crashes
- **Detailed Error Messages**: Clear error responses for debugging
- **Transaction Safety**: Database rollback on storage failures

### Security & Authentication
- **Bearer Token Authentication**: Secure API access with configurable tokens
- **Input Validation**: Comprehensive validation of all inputs
- **SQL Injection Protection**: Parameterized queries and ActiveRecord validations

### Production-Ready Features
- **Health Check Endpoints**: Monitoring and uptime verification
- **Comprehensive Testing**: Unit tests for all storage services and API endpoints
- **Docker Support**: Containerized deployment with docker-compose
- **Environment Configuration**: Flexible configuration via environment variables

## 🏗️ Architecture Overview

### Layered Architecture Design

```
┌─────────────────────────────────────────────────────────────┐
│                    API Layer (Controllers)                   │
├─────────────────────────────────────────────────────────────┤
│                 Business Logic (Models)                     │
├─────────────────────────────────────────────────────────────┤
│              Storage Management (Services)                  │
├─────────────────────────────────────────────────────────────┤
│              Storage Implementations (Adapters)             │
├─────────────────────────────────────────────────────────────┤
│              External Services (S3, FTP, etc.)            │
└─────────────────────────────────────────────────────────────┘
```

### Core Components

1. **Storage Manager** (`Storage::StorageManager`)
   - Central orchestrator for all storage operations
   - Handles configuration management
   - Provides unified interface for blob operations

2. **Storage Factory** (`Storage::StorageFactory`)
   - Creates appropriate storage service instances
   - Maps service names to implementation classes
   - Validates service availability

3. **Base Storage Service** (`Storage::BaseStorageService`)
   - Abstract base class defining common interface
   - Provides helper methods for data encoding/decoding
   - Ensures consistent behavior across implementations

4. **Storage Implementations**
   - `LocalStorageService`: File system storage
   - `S3StorageService`: S3-compatible object storage with **custom AWS S3 protocol implementation**
   - `FtpStorageService`: FTP server storage
   - `DatabaseStorageService`: Direct database storage

## 📊 Database Schema

### `blobs` Table
```sql
CREATE TABLE blobs (
  id VARCHAR PRIMARY KEY,           -- Unique blob identifier
  size INTEGER NOT NULL,            -- Size in bytes
  storage_service VARCHAR NOT NULL, -- Storage service used
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);
```

### `blob_data` Table (for database storage)
```sql
CREATE TABLE blob_data (
  blob_id VARCHAR PRIMARY KEY,      -- References blobs.id
  data BYTEA NOT NULL,             -- Binary data
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);
```

## 🔧 Setup Instructions

### Prerequisites
- **Ruby 3.3.0+**
- **PostgreSQL 12+**
- **Bundler**
- **Docker** (optional, for containerized services)

### Dependencies
- **Zero External SDKs**: No AWS SDK or heavy external dependencies
- **Pure Ruby**: Uses only standard library components
- **Minimal Footprint**: Lightweight and fast startup

### Installation Steps

1. **Clone the repository**
```bash
git clone <repository-url>
cd simple_drive
```

2. **Install dependencies**
```bash
bundle install
```

3. **Set up environment variables**
```bash
cp env.example .env
# Edit .env with your configuration
```

4. **Set up the database**
```bash
rails db:create
rails db:migrate
```

5. **Start the server**
```bash
rails server
```

The API will be available at `http://localhost:3000`

### Environment Configuration

#### Required Variables
```bash
# Authentication
AUTH_TOKEN=simple_drive_secret_token_2024

# Storage Service (choose one)
STORAGE_SERVICE=local  # Options: local, s3, ftp, database

# Database
DATABASE_USERNAME=postgres
DATABASE_PASSWORD=password
DATABASE_HOST=localhost
DATABASE_PORT=5432
```

#### Storage-Specific Configuration

**S3/MinIO Storage:**
```bash
STORAGE_SERVICE=s3
MINIO_ENDPOINT=http://localhost:9000
MINIO_ACCESS_KEY=your_access_key
MINIO_SECRET_KEY=your_secret_key
MINIO_REGION=us-east-1
MINIO_BUCKET=simple-drive-blobs
```

**FTP Storage:**
```bash
STORAGE_SERVICE=ftp
FTP_HOST=your.ftp.server.com
FTP_PORT=21
FTP_USERNAME=your_username
FTP_PASSWORD=your_password
FTP_REMOTE_PATH=/blobs
```

## 🔌 API Endpoints

### Authentication
All blob endpoints require Bearer token authentication:
```
Authorization: Bearer simple_drive_secret_token_2024
```

### Health Check
```http
GET /api/v1/health
```
Returns application health status and uptime information.

### Create Blob
```http
POST /api/v1/blobs
Content-Type: application/json
Authorization: Bearer your_token_here

{
  "id": "unique-blob-id",
  "data": "SGVsbG8gV29ybGQ="
}
```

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
```http
GET /api/v1/blobs/:id
Authorization: Bearer your_token_here
```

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

### Error Responses
- `400 Bad Request`: Invalid input parameters
- `401 Unauthorized`: Missing or invalid authentication token
- `404 Not Found`: Blob not found
- `503 Service Unavailable`: Storage service not configured or unavailable
- `500 Internal Server Error`: Storage service error

## 🧪 Testing Strategy

### Test Structure
The project includes comprehensive unit tests for all components:

```
test/
├── controllers/api/v1/
│   └── blobs_controller_test.rb      # API endpoint tests
├── models/
│   ├── blob_test.rb                  # Blob model tests
│   └── blob_data_test.rb             # BlobData model tests
└── services/storage/
    ├── storage_manager_test.rb       # Storage manager tests
    └── implementation/
        ├── local_storage_service_test.rb
        ├── s3_storage_service_test.rb
        ├── ftp_storage_service_test.rb
        └── database_storage_service_test.rb
```

### Running Tests

**Run all tests:**
```bash
rails test
```

**Run specific test files:**
```bash
rails test test/services/storage/storage_manager_test.rb
rails test test/controllers/api/v1/blobs_controller_test.rb
```

**Run tests with coverage:**
```bash
# Install simplecov gem first
rails test
```

### Test Features
- **Isolated Tests**: Each test cleans up after itself
- **Service Validation**: Tests skip when external services aren't configured
- **Error Handling**: Tests verify proper error responses
- **Data Integrity**: Tests ensure data consistency across operations

## 🔧 Custom AWS S3 Protocol Implementation

### Why We Built Our Own S3 Client

Instead of using the official AWS SDK, we implemented our own **AWS S3 protocol client** (`S3::HttpClient`) for several key reasons:

#### **1. Zero Dependencies**
- **No AWS SDK**: Eliminates the heavy `aws-sdk-s3` gem dependency
- **Pure Ruby**: Uses only standard library (`net/http`, `openssl`, `digest`)
- **Lightweight**: Significantly smaller footprint and faster startup

#### **2. Full Control**
- **Custom Error Handling**: Tailored error messages and handling strategies
- **Performance Optimization**: Fine-tuned HTTP timeouts and connection handling
- **Debugging**: Complete visibility into the authentication and request process

#### **3. AWS Signature Version 4 Implementation**
Our custom client implements the complete AWS Signature Version 4 authentication protocol:

```ruby
# Authentication Flow
def sign_request(method, uri, headers, payload_hash, timestamp)
  # 1. Create canonical request
  canonical_request = create_canonical_request(method, uri, headers, payload_hash)
  
  # 2. Create string to sign
  string_to_sign = create_string_to_sign(canonical_request, timestamp)
  
  # 3. Generate signature using HMAC-SHA256
  signature = generate_signature(string_to_sign, timestamp[:date_stamp])
  
  # 4. Add Authorization header
  authorization_header = create_authorization_header(signature, timestamp[:date_stamp], headers)
end
```

#### **4. Complete S3 API Compatibility**
- **All Operations**: `put_object`, `get_object`, `head_object`, `delete_object`, `head_bucket`, `create_bucket`
- **AWS SDK Interface**: Maintains the same method signatures for easy replacement
- **Response Format**: Returns compatible response objects

#### **5. Production-Ready Features**
- **Credential Validation**: Validates required credentials during initialization
- **HTTP Timeouts**: Configurable connection and read timeouts
- **SSL Support**: Automatic HTTPS detection and configuration
- **Error Handling**: Comprehensive error handling with descriptive messages

### Technical Implementation Details

#### **File Structure**
```
app/services/storage/implementation/s3/
├── s3_custom_client.rb      # Custom AWS S3 protocol implementation
└── s3_storage_service.rb    # S3 storage service using custom client
```

#### **Key Components**
- **`S3::HttpClient`**: Core HTTP client implementing AWS Signature V4
- **`S3StorageService`**: High-level storage service using the custom client
- **Authentication**: Complete AWS Signature Version 4 implementation
- **Error Handling**: Production-grade error handling and validation

#### **Benefits Over AWS SDK**
- **Smaller Bundle**: No heavy AWS SDK dependency
- **Faster Startup**: Reduced initialization time
- **Better Control**: Full control over HTTP communication
- **Easier Debugging**: Clear visibility into authentication process
- **Custom Features**: Tailored error handling and performance optimizations

## 🔄 Storage Service Strategy

### Fixed Configuration Approach
The system uses a **fixed storage service configuration** strategy:

1. **Single Configuration**: Set `STORAGE_SERVICE` environment variable once
2. **All New Blobs**: Use the configured storage service
3. **No User Choice**: Storage service is determined by configuration, not user input

### Dynamic Retrieval Strategy
For data retrieval, the system uses **dynamic service selection**:

1. **Metadata Lookup**: Determines which storage service was used when the blob was created
2. **Service Routing**: Automatically routes requests to the correct storage service
3. **Error Handling**: Gracefully handles service unavailability

### Example Scenarios

**Scenario 1: Service Migration**
```ruby
# Initially configured for S3
ENV['STORAGE_SERVICE'] = 's3'
blob = storage_manager.save_blob("file1", data1)

# Later, configuration changes to local storage
ENV['STORAGE_SERVICE'] = 'local'
# System still retrieves from S3 because that's where the blob was stored
data = storage_manager.get_blob("file1")  # Retrieves from S3
```

**Scenario 2: Service Unavailability**
```ruby
# If S3 service becomes unavailable but blob was stored there
blob = Blob.find("file1")  # blob stored in S3
blob.retrieve_data  # Returns 503 Service Unavailable error
```

## 🛠️ Development Workflow

### Adding New Storage Services

1. **Create Implementation Class**
```ruby
# app/services/storage/implementation/new_storage_service.rb
module Storage
  module Implementation
    class NewStorageService < Storage::BaseStorageService
      def initialize(config = {})
        # Initialize your service
      end

      def store_blob(blob_id, data)
        # Implement storage logic
      end

      def retrieve(blob_id)
        # Implement retrieval logic
      end

      def delete_blob(blob_id)
        # Implement deletion logic
      end

      def service_name
        "new_service"
      end
    end
  end
end
```

2. **Register in Factory**
```ruby
# app/services/storage/storage_factory.rb
STORAGE_SERVICES = {
  "local" => Storage::Implementation::LocalStorageService,
  "s3" => Storage::Implementation::S3StorageService,
  "ftp" => Storage::Implementation::FtpStorageService,
  "database" => Storage::Implementation::DatabaseStorageService,
  "new_service" => Storage::Implementation::NewStorageService  # Add this line
}.freeze
```

3. **Add Tests**
```ruby
# test/services/storage/implementation/new_storage_service_test.rb
class NewStorageServiceTest < ActiveSupport::TestCase
  # Add comprehensive tests
end
```

### Code Quality Tools

**RuboCop (Code Style):**
```bash
bundle exec rubocop
bundle exec rubocop --auto-correct
```

**Brakeman (Security):**
```bash
bundle exec brakeman
```

**Database Console:**
```bash
rails dbconsole
```

## 🚀 Deployment

### Docker Deployment
The project includes Docker support for easy deployment:

```bash
# Build and start services
docker-compose up --build

# Run in background
docker-compose up -d

# View logs
docker-compose logs -f
```

### Production Considerations

1. **Environment Variables**: Set all required environment variables
2. **Database**: Use production-grade PostgreSQL instance
3. **Storage Services**: Configure production storage services (S3, FTP)
4. **Monitoring**: Set up health check monitoring
5. **Logging**: Configure appropriate log levels
6. **Security**: Use strong authentication tokens

## 📚 Key Learning Points

### For Junior Developers

1. **Service-Oriented Architecture**: Learn how to design modular, testable services
2. **Error Handling**: Understand proper exception handling and error propagation
3. **Configuration Management**: See how to handle multiple environments and services
4. **Testing Strategies**: Learn comprehensive testing approaches for external dependencies
5. **API Design**: Understand RESTful API design principles
6. **Database Design**: Learn about data modeling and relationships
7. **Protocol Implementation**: Study how to implement complex protocols like AWS Signature V4
8. **Custom HTTP Clients**: Learn to build production-ready HTTP clients without external dependencies

### Design Patterns Used

- **Factory Pattern**: `StorageFactory` creates appropriate service instances
- **Strategy Pattern**: Different storage implementations with common interface
- **Adapter Pattern**: Storage services adapt external APIs to common interface
- **Template Method**: `BaseStorageService` defines common behavior
- **Dependency Injection**: Services receive configuration through constructors

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

---

**Built with ❤️ using Rails 8.0, PostgreSQL, and modern Ruby practices**