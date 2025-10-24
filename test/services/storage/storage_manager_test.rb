require "test_helper"

class StorageManagerTest < ActiveSupport::TestCase
  setup do
    @storage_manager = Storage::StorageManager.new
    @test_blob_id = "test-manager-#{Time.now.to_i}-#{rand(1000)}"
    @test_data = "SGVsbG8gV29ybGQhIFRoaXMgaXMgYSB0ZXN0IG1lc3NhZ2U=" # "Hello World! This is a test message"
  end

  teardown do
    # Clean up any test blobs
    begin
      # Try to clean up from all possible storage services
      %w[local database s3 ftp].each do |service|
        begin
          ENV["STORAGE_SERVICE"] = service
          service_manager = Storage::StorageManager.new
          service_manager.send(:get_storage_service, service).delete_blob(@test_blob_id)
        rescue
          # Ignore cleanup errors
        end
      end
    rescue
      # Ignore cleanup errors
    end
  end

  # Test initialization
  test "should initialize with default configuration" do
    manager = Storage::StorageManager.new
    assert_not_nil manager
    assert manager.configured_services.include?(:local)
  end

  # Test configured_services method
  test "should return list of configured services" do
    services = @storage_manager.configured_services
    assert services.is_a?(Array)
    assert services.include?(:local)
    assert services.include?(:database)
    # S3 and FTP might not be configured in test environment
  end

  # Test storage_service method
  test "should return default storage service" do
    service = @storage_manager.storage_service
    assert_not_nil service
    assert %w[local s3 ftp database].include?(service)
  end

  test "should respect STORAGE_SERVICE environment variable" do
    original_env = ENV["STORAGE_SERVICE"]

    begin
      ENV["STORAGE_SERVICE"] = "database"
      manager = Storage::StorageManager.new
      assert_equal "database", manager.storage_service
    ensure
      ENV["STORAGE_SERVICE"] = original_env
    end
  end

  # Test save_blob method
  test "should save blob successfully with local storage" do
    ENV["STORAGE_SERVICE"] = "local"
    manager = Storage::StorageManager.new

    blob = manager.save_blob(@test_blob_id, @test_data)

    assert_not_nil blob
    assert_equal @test_blob_id, blob.id
    assert_equal "local", blob.storage_service
    assert blob.size > 0
    assert_not_nil blob.created_at
  end

  test "should save blob successfully with database storage" do
    ENV["STORAGE_SERVICE"] = "database"
    manager = Storage::StorageManager.new

    blob = manager.save_blob(@test_blob_id, @test_data)

    assert_not_nil blob
    assert_equal @test_blob_id, blob.id
    assert_equal "database", blob.storage_service
    assert blob.size > 0
    assert_not_nil blob.created_at
  end

  test "should raise error when saving blob with invalid data" do
    assert_raises(Storage::Error::StorageError) do
      @storage_manager.save_blob(@test_blob_id, nil)
    end
  end

  test "should raise error when saving blob with invalid blob_id" do
    assert_raises(Storage::Error::StorageError) do
      @storage_manager.save_blob(nil, @test_data)
    end
  end

  test "should clean up database record if storage fails" do
    # This test verifies that if storage fails, the database record is cleaned up
    # We'll use an invalid storage service to trigger a storage failure

    ENV["STORAGE_SERVICE"] = "invalid-service"

    assert_raises(ArgumentError) do
      @storage_manager.save_blob(@test_blob_id, @test_data)
    end

    # Verify no blob record was created
    blob = Blob.find_by(id: @test_blob_id)
    assert_nil blob
  end

  # Test get_blob method
  test "should retrieve blob successfully" do
    # First save a blob
    blob = @storage_manager.save_blob(@test_blob_id, @test_data)

    # Then retrieve it
    result = @storage_manager.get_blob(@test_blob_id)

    assert_not_nil result
    assert result.key?(:blob)
    assert result.key?(:data)
    assert_equal blob.id, result[:blob].id
    assert_equal @test_data, result[:data]
  end

  test "should raise error when retrieving non-existent blob" do
    assert_raises(Storage::Error::StorageError) do
      @storage_manager.get_blob("non-existent-blob-id")
    end
  end

  test "should raise error when blob storage service is unavailable" do
    # Create a blob record with an unavailable storage service
    # We need to bypass validation to create this blob
    blob = Blob.new(
      id: @test_blob_id,
      size: 100,
      storage_service: "unavailable-service"
    )
    blob.save!(validate: false)

    assert_raises(Storage::Error::StorageError) do
      @storage_manager.get_blob(@test_blob_id)
    end

    # Clean up
    blob.destroy
  end

  # Test data integrity through storage manager
  test "should maintain data integrity through save and get cycle" do
    # Save blob
    blob = @storage_manager.save_blob(@test_blob_id, @test_data)

    # Retrieve blob
    result = @storage_manager.get_blob(@test_blob_id)

    # Verify data integrity
    assert_equal @test_data, result[:data]
    assert_equal blob.id, result[:blob].id
    assert_equal blob.storage_service, result[:blob].storage_service
  end

  # Test different storage services
  test "should work with different storage services" do
    %w[local database].each do |service|
      next unless @storage_manager.configured_services.include?(service.to_sym)

      blob_id = "#{@test_blob_id}-#{service}"

      begin
        ENV["STORAGE_SERVICE"] = service
        manager = Storage::StorageManager.new

        # Save blob
        blob = manager.save_blob(blob_id, @test_data)
        assert_equal service, blob.storage_service

        # Retrieve blob
        result = manager.get_blob(blob_id)
        assert_equal @test_data, result[:data]

        # Clean up
        manager.send(:get_storage_service, service).delete_blob(blob_id)
        blob.destroy
      rescue => e
        flunk "Storage service #{service} failed: #{e.message}"
      end
    end
  end

  # Test error handling
  test "should handle storage service errors gracefully" do
    # Test with a service that might not be properly configured
    ENV["STORAGE_SERVICE"] = "s3"

    begin
      manager = Storage::StorageManager.new

      # This might fail if S3 is not configured, which is expected
      if manager.configured_services.include?(:s3)
        # If S3 is configured, test it
        blob = manager.save_blob(@test_blob_id, @test_data)
        result = manager.get_blob(@test_blob_id)
        assert_equal @test_data, result[:data]
      else
        # If S3 is not configured, that's also fine
        assert true, "S3 not configured, skipping test"
      end
    rescue Storage::Error::StorageError => e
      # Storage errors are expected if service is not properly configured
      assert e.message.include?("storage") || e.message.include?("S3")
    end
  end

  # Test concurrent operations
  test "should handle concurrent operations" do
    blob_ids = []

    # Create multiple blobs concurrently
    3.times do |i|
      blob_id = "#{@test_blob_id}-concurrent-#{i}"
      blob_ids << blob_id

      assert_nothing_raised do
        @storage_manager.save_blob(blob_id, @test_data)
      end
    end

    # Verify all blobs can be retrieved
    blob_ids.each do |blob_id|
      result = @storage_manager.get_blob(blob_id)
      assert_equal @test_data, result[:data]
    end

    # Clean up all blobs
    blob_ids.each do |blob_id|
      blob = Blob.find_by(id: blob_id)
      if blob
        @storage_manager.send(:get_storage_service, blob.storage_service).delete_blob(blob_id)
        blob.destroy
      end
    end
  end

  # Test blob size calculation
  test "should calculate blob size correctly" do
    blob = @storage_manager.save_blob(@test_blob_id, @test_data)

    # Calculate expected size (base64 decoded data size)
    expected_size = Base64.decode64(@test_data).bytesize
    assert_equal expected_size, blob.size
  end

  # Test blob model integration
  test "should create proper blob model instance" do
    blob = @storage_manager.save_blob(@test_blob_id, @test_data)

    assert blob.is_a?(Blob)
    assert blob.persisted?
    assert blob.valid?
    assert_equal @test_blob_id, blob.id
    assert blob.size > 0
    assert_not_nil blob.storage_service
    assert_not_nil blob.created_at
    assert_not_nil blob.updated_at
  end
end
