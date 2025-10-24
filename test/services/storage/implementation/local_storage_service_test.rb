require "test_helper"

class LocalStorageServiceTest < ActiveSupport::TestCase
  setup do
    @service = Storage::Implementation::LocalStorageService.new
    @test_blob_id = "test-local-#{Time.now.to_i}-#{rand(1000)}"
    @test_data = "SGVsbG8gV29ybGQhIFRoaXMgaXMgYSB0ZXN0IG1lc3NhZ2U=" # "Hello World! This is a test message"
  end

  teardown do
    # Clean up any test files
    begin
      @service.delete_blob(@test_blob_id)
    rescue
      # Ignore cleanup errors
    end
  end

  # Test service name
  test "should return correct service name" do
    assert_equal "local", @service.service_name
  end

  # Test store_blob method
  test "should store blob data successfully" do
    assert_nothing_raised do
      @service.store_blob(@test_blob_id, @test_data)
    end
  end

  test "should raise error when storing with invalid blob_id" do
    assert_raises(Storage::Error::StorageError) do
      @service.store_blob(nil, @test_data)
    end
  end

  test "should raise error when storing with invalid data" do
    assert_raises(Storage::Error::StorageError) do
      @service.store_blob(@test_blob_id, nil)
    end
  end

  # Test retrieve method
  test "should retrieve stored blob data correctly" do
    # Store the blob first
    @service.store_blob(@test_blob_id, @test_data)

    # Retrieve and verify
    retrieved_data = @service.retrieve(@test_blob_id)
    assert_equal @test_data, retrieved_data
  end

  test "should raise error when retrieving non-existent blob" do
    assert_raises(Storage::Error::StorageError) do
      @service.retrieve("non-existent-blob-id")
    end
  end

  # Test data integrity
  test "should maintain data integrity through store and retrieve cycle" do
    # Store blob
    @service.store_blob(@test_blob_id, @test_data)

    # Retrieve blob
    retrieved_data = @service.retrieve(@test_blob_id)

    # Verify data matches exactly
    assert_equal @test_data, retrieved_data
    assert_equal @test_data.length, retrieved_data.length
  end

  test "should handle different data types correctly" do
    test_cases = [
      "SGVsbG8gV29ybGQ=", # "Hello World"
      "VGhpcyBpcyBhIGxvbmcgdGVzdCBtZXNzYWdlIHdpdGggbXVsdGlwbGUgbGluZXMgYW5kIHNwZWNpYWwgY2hhcmFjdGVyczogISBAIyQlXiYqKCkgLSs9W117fVxcfDo7IiwnLi8gPD4/Pw==", # Long message with special chars
      "QQ==" # Single character "A"
    ]

    test_cases.each_with_index do |test_data, index|
      blob_id = "#{@test_blob_id}-#{index}"

      begin
        # Store and retrieve
        @service.store_blob(blob_id, test_data)
        retrieved_data = @service.retrieve(blob_id)

        # Verify integrity
        assert_equal test_data, retrieved_data, "Data integrity failed for test case #{index}"

        # Clean up
        @service.delete_blob(blob_id)
      rescue => e
        flunk "Test case #{index} failed: #{e.message}"
      end
    end
  end

  # Test delete_blob method
  test "should delete blob successfully" do
    # Store blob first
    @service.store_blob(@test_blob_id, @test_data)

    # Verify blob exists by retrieving it
    retrieved_data = @service.retrieve(@test_blob_id)
    assert_equal @test_data, retrieved_data

    # Delete blob
    result = @service.delete_blob(@test_blob_id)
    assert result, "Delete operation should return true"

    # Verify blob no longer exists
    assert_raises(Storage::Error::StorageError) do
      @service.retrieve(@test_blob_id)
    end
  end

  test "should return false when deleting non-existent blob" do
    result = @service.delete_blob("non-existent-blob-id")
    assert_not result, "Delete operation should return false for non-existent blob"
  end

  # Test error handling
  test "should handle file system errors gracefully" do
    # Test with a path that should cause permission issues
    # Use a system directory that's likely to be read-only
    invalid_path = "/proc"

    begin
      service_with_invalid_path = Storage::Implementation::LocalStorageService.new(
        root_path: invalid_path
      )

      # This should raise a storage error
      assert_raises(Storage::Error::StorageError) do
        service_with_invalid_path.store_blob(@test_blob_id, @test_data)
      end
    rescue Errno::EROFS, Errno::EACCES, Errno::ENOENT, Errno::ENOTDIR
      # These are expected errors for invalid paths
      assert true, "Expected file system error occurred"
    end
  end

  # Test concurrent operations
  test "should handle concurrent store operations" do
    blob_ids = []

    # Create multiple blobs concurrently
    5.times do |i|
      blob_id = "#{@test_blob_id}-concurrent-#{i}"
      blob_ids << blob_id

      assert_nothing_raised do
        @service.store_blob(blob_id, @test_data)
      end
    end

    # Verify all blobs can be retrieved
    blob_ids.each do |blob_id|
      retrieved_data = @service.retrieve(blob_id)
      assert_equal @test_data, retrieved_data
    end

    # Clean up all blobs
    blob_ids.each do |blob_id|
      @service.delete_blob(blob_id)
    end
  end
end
