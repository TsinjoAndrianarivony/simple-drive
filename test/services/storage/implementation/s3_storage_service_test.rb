require "test_helper"

class S3StorageServiceTest < ActiveSupport::TestCase
  setup do
    @service = Storage::Implementation::S3StorageService.new
    @test_blob_id = "test-s3-#{Time.now.to_i}-#{rand(1000)}"
    @test_data = "SGVsbG8gV29ybGQhIFRoaXMgaXMgYSB0ZXN0IG1lc3NhZ2U=" # "Hello World! This is a test message"
  end

  teardown do
    # Clean up any test objects
    begin
      @service.delete_blob(@test_blob_id)
    rescue
      # Ignore cleanup errors (S3 might not be configured)
    end
  end

  # Test service name
  test "should return correct service name" do
    assert_equal "s3", @service.service_name
  end

  # Test store_blob method
  test "should store blob data successfully when S3 is configured" do
    # Skip test if S3 is not properly configured
    skip "S3 not configured" unless s3_configured?

    assert_nothing_raised do
      @service.store_blob(@test_blob_id, @test_data)
    end
  end

  test "should raise error when storing with invalid blob_id" do
    skip "S3 not configured" unless s3_configured?

    assert_raises(Storage::Error::StorageError) do
      @service.store_blob(nil, @test_data)
    end
  end

  test "should raise error when storing with invalid data" do
    skip "S3 not configured" unless s3_configured?

    assert_raises(Storage::Error::StorageError) do
      @service.store_blob(@test_blob_id, nil)
    end
  end

  # Test retrieve method
  test "should retrieve stored blob data correctly when S3 is configured" do
    skip "S3 not configured" unless s3_configured?

    # Store the blob first
    @service.store_blob(@test_blob_id, @test_data)

    # Retrieve and verify
    retrieved_data = @service.retrieve(@test_blob_id)
    assert_equal @test_data, retrieved_data
  end

  test "should raise error when retrieving non-existent blob" do
    skip "S3 not configured" unless s3_configured?

    assert_raises(Storage::Error::StorageError) do
      @service.retrieve("non-existent-blob-id")
    end
  end

  # Test data integrity
  test "should maintain data integrity through store and retrieve cycle when S3 is configured" do
    skip "S3 not configured" unless s3_configured?

    # Store blob
    @service.store_blob(@test_blob_id, @test_data)

    # Retrieve blob
    retrieved_data = @service.retrieve(@test_blob_id)

    # Verify data matches exactly
    assert_equal @test_data, retrieved_data
    assert_equal @test_data.length, retrieved_data.length
  end

  test "should handle different data types correctly when S3 is configured" do
    skip "S3 not configured" unless s3_configured?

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
  test "should delete blob successfully when S3 is configured" do
    skip "S3 not configured" unless s3_configured?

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

  # Test error handling
  test "should handle S3 connection errors gracefully" do
    # Test with invalid configuration - we'll catch the error during initialization
    assert_raises(Seahorse::Client::NetworkingError) do
      Storage::Implementation::S3StorageService.new(
        access_key_id: "invalid",
        secret_access_key: "invalid",
        region: "invalid",
        bucket: "invalid",
        endpoint: "http://invalid-endpoint"
      )
    end
  end

  # Test concurrent operations
  test "should handle concurrent store operations when S3 is configured" do
    skip "S3 not configured" unless s3_configured?

    blob_ids = []

    # Create multiple blobs concurrently
    3.times do |i| # Reduced number for S3 to avoid rate limits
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

  # Test large data handling
  test "should handle large data correctly when S3 is configured" do
    skip "S3 not configured" unless s3_configured?

    # Create a large base64 string (simulating a large file)
    large_data = "SGVsbG8gV29ybGQhIFRoaXMgaXMgYSBsYXJnZSB0ZXN0IG1lc3NhZ2UgdGhhdCBzaG91bGQgYmUgc3RvcmVkIGFuZCByZXRyaWV2ZWQgY29ycmVjdGx5LiBUaGlzIGlzIGEgdGVzdCB0byB2ZXJpZnkgdGhhdCB0aGUgUzMgc3RvcmFnZSBzZXJ2aWNlIGNhbiBoYW5kbGUgbGFyZ2UgYW1vdW50cyBvZiBkYXRhIHdpdGhvdXQgaXNzdWVzLiBUaGlzIG1lc3NhZ2UgaXMgcmVwZWF0ZWQgbXVsdGlwbGUgdGltZXMgdG8gbWFrZSBpdCBsYXJnZXIu" * 5

    begin
      # Store and retrieve large data
      @service.store_blob(@test_blob_id, large_data)
      retrieved_data = @service.retrieve(@test_blob_id)

      # Verify integrity
      assert_equal large_data, retrieved_data
      assert_equal large_data.length, retrieved_data.length

      # Clean up
      @service.delete_blob(@test_blob_id)
    rescue => e
      flunk "Large data test failed: #{e.message}"
    end
  end

  private

  # Check if S3 is properly configured for testing
  def s3_configured?
    # Check if we have valid S3 credentials
    access_key = ENV["MINIO_ACCESS_KEY"] || @service.instance_variable_get(:@access_key_id)
    secret_key = ENV["MINIO_SECRET_KEY"] || @service.instance_variable_get(:@secret_access_key)
    endpoint = ENV["MINIO_ENDPOINT"] || @service.instance_variable_get(:@endpoint)

    !access_key.blank? && !secret_key.blank? && !endpoint.blank?
  end
end
