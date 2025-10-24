class CreateBlobData < ActiveRecord::Migration[8.0]
  def change
    create_table :blob_data, id: false do |t|
      # Use string blob_id as primary key to match blob records
      t.string :blob_id, primary_key: true
      # Store base64 encoded data as text
      t.text :data, null: false
      
      t.timestamps
    end
    
    # Add index on blob_id for faster lookups
    add_index :blob_data, :blob_id, unique: true
  end
end
