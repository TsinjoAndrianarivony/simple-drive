class BlobData < ApplicationRecord
  # Set the primary key to blob_id
  self.primary_key = "blob_id"

  # Validations
  validates :blob_id, presence: true, uniqueness: true
  validates :data, presence: true

  # Scopes for common queries
  scope :recent, -> { order(created_at: :desc) }
  scope :by_blob_id, ->(id) { where(blob_id: id) }

  # Instance methods for data inspection

  # Get the size of the stored data
  # @return [Integer] Size in bytes
  def data_size
    data&.bytesize || 0
  end

  # Check if data is empty
  # @return [Boolean] Whether data is empty
  def empty?
    data.blank?
  end
end
