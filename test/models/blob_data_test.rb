require "test_helper"

class BlobDataTest < ActiveSupport::TestCase
  setup do
    # Clean up any existing test data
    BlobData.delete_all
  end

  teardown do
    # Clean up test data after each test
    BlobData.delete_all
  end

  # Test model validations
  test "should require blob_id" do
    blob_data = BlobData.new(data: "test data")
    assert_not blob_data.valid?
    assert_includes blob_data.errors[:blob_id], "can't be blank"
  end

  test "should require data" do
    blob_data = BlobData.new(blob_id: "test-id")
    assert_not blob_data.valid?
    assert_includes blob_data.errors[:data], "can't be blank"
  end

  test "should enforce unique blob_id" do
    BlobData.create!(blob_id: "test-id", data: "test data")

    blob_data = BlobData.new(blob_id: "test-id", data: "other data")
    assert_not blob_data.valid?
    assert_includes blob_data.errors[:blob_id], "has already been taken"
  end

  # Test instance methods
  test "data_size should return correct size" do
    blob_data = BlobData.new(blob_id: "test-id", data: "test data")
    assert_equal 9, blob_data.data_size
  end

  test "data_size should return 0 for nil data" do
    blob_data = BlobData.new(blob_id: "test-id", data: nil)
    assert_equal 0, blob_data.data_size
  end

  test "empty? should return true for blank data" do
    blob_data = BlobData.new(blob_id: "test-id", data: "")
    assert blob_data.empty?

    blob_data = BlobData.new(blob_id: "test-id", data: nil)
    assert blob_data.empty?
  end

  test "empty? should return false for data with content" do
    blob_data = BlobData.new(blob_id: "test-id", data: "test data")
    assert_not blob_data.empty?
  end

  # Test scopes
  test "recent scope should order by created_at desc" do
    BlobData.create!(blob_id: "first", data: "first data")
    sleep(0.01) # Ensure different timestamps
    BlobData.create!(blob_id: "second", data: "second data")

    recent_blobs = BlobData.recent
    assert_equal "second", recent_blobs.first.blob_id
    assert_equal "first", recent_blobs.last.blob_id
  end

  test "by_blob_id scope should filter by blob_id" do
    BlobData.create!(blob_id: "test-1", data: "data 1")
    BlobData.create!(blob_id: "test-2", data: "data 2")

    filtered_blobs = BlobData.by_blob_id("test-1")
    assert_equal 1, filtered_blobs.count
    assert_equal "test-1", filtered_blobs.first.blob_id
  end
end
