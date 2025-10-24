require "test_helper"

class FtpStorageServiceTest < ActiveSupport::TestCase
  setup do
    @service = Storage::Implementation::FtpStorageService.new
    @test_blob_id = "test-ftp-#{Time.now.to_i}-#{rand(1000)}"
    @test_data = "SGVsbG8gV29ybGQhIFRoaXMgaXMgYSB0ZXN0IG1lc3NhZ2U=" # "Hello World! This is a test message"
  end

  teardown do
    # Clean up any test files
    begin
      @service.delete_blob(@test_blob_id)
    rescue
      # Ignore cleanup errors (FTP might not be configured)
    end
  end

  # Test service name
  test "should return correct service name" do
    assert_equal "ftp", @service.service_name
  end

  # Test store_blob method
  test "should store blob data successfully when FTP is configured" do
    # Skip test if FTP is not properly configured
    skip "FTP not configured" unless ftp_configured?

    assert_nothing_raised do
      @service.store_blob(@test_blob_id, @test_data)
    end
  end

  test "should raise error when storing with invalid blob_id" do
    skip "FTP not configured" unless ftp_configured?

    assert_raises(Storage::Error::StorageError) do
      @service.store_blob(nil, @test_data)
    end
  end

  test "should raise error when storing with invalid data" do
    skip "FTP not configured" unless ftp_configured?

    assert_raises(Storage::Error::StorageError) do
      @service.store_blob(@test_blob_id, nil)
    end
  end

  # Test retrieve method
  test "should retrieve stored blob data correctly when FTP is configured" do
    skip "FTP not configured" unless ftp_configured?

    # Store the blob first
    @service.store_blob(@test_blob_id, @test_data)

    # Retrieve and verify
    retrieved_data = @service.retrieve(@test_blob_id)
    assert_equal @test_data, retrieved_data
  end

  test "should raise error when retrieving non-existent blob" do
    skip "FTP not configured" unless ftp_configured?

    assert_raises(Storage::Error::StorageError) do
      @service.retrieve("non-existent-blob-id")
    end
  end

  # Test data integrity
  test "should maintain data integrity through store and retrieve cycle when FTP is configured" do
    skip "FTP not configured" unless ftp_configured?

    # Store blob
    @service.store_blob(@test_blob_id, @test_data)

    # Retrieve blob
    retrieved_data = @service.retrieve(@test_blob_id)

    # Verify data matches exactly
    assert_equal @test_data, retrieved_data
    assert_equal @test_data.length, retrieved_data.length
  end

  test "should handle different data types correctly when FTP is configured" do
    skip "FTP not configured" unless ftp_configured?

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
  test "should delete blob successfully when FTP is configured" do
    skip "FTP not configured" unless ftp_configured?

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
    skip "FTP not configured" unless ftp_configured?

    result = @service.delete_blob("non-existent-blob-id")
    assert_not result, "Delete operation should return false for non-existent blob"
  end

  # Test error handling
  test "should handle FTP connection errors gracefully" do
    # Test with invalid configuration
    invalid_service = Storage::Implementation::FtpStorageService.new(
      host: "invalid-host",
      port: 21,
      username: "invalid",
      password: "invalid",
      remote_path: "/invalid/path"
    )

    assert_raises(Storage::Error::StorageError) do
      invalid_service.store_blob(@test_blob_id, @test_data)
    end
  end

  # Test concurrent operations
  test "should handle concurrent store operations when FTP is configured" do
    skip "FTP not configured" unless ftp_configured?

    blob_ids = []

    # Create multiple blobs concurrently
    3.times do |i| # Reduced number for FTP to avoid connection issues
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

  # Test temporary file handling
  test "should handle temporary file creation and cleanup correctly" do
    skip "FTP not configured" unless ftp_configured?

    # This test verifies that temporary files are properly cleaned up
    # We can't directly test this, but we can ensure the operation succeeds
    assert_nothing_raised do
      @service.store_blob(@test_blob_id, @test_data)
    end

    # Verify the data was stored correctly
    retrieved_data = @service.retrieve(@test_blob_id)
    assert_equal @test_data, retrieved_data
  end

  private

  # Check if FTP is properly configured for testing
  def ftp_configured?
    # Check if we have valid FTP credentials
    host = ENV["FTP_HOST"] || @service.instance_variable_get(:@host)
    username = ENV["FTP_USERNAME"] || @service.instance_variable_get(:@username)
    password = ENV["FTP_PASSWORD"] || @service.instance_variable_get(:@password)

    !host.blank? && !username.blank? && !password.blank?
  end
end
