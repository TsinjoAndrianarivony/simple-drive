class CreateBlobs < ActiveRecord::Migration[8.0]
  def change
    create_table :blobs, id: false do |t|
      # Use string id as primary key
      t.string :id, primary_key: true
      t.integer :size, null: false
      t.string :storage_service, null: false

      t.timestamps
    end
    
    # Add index on id for faster lookups
    add_index :blobs, :id, unique: true
  end
end
