class ChangeBlobDataToBinary < ActiveRecord::Migration[8.0]
  def up
    # Add a new binary column
    add_column :blob_data, :data_binary, :binary

    # Convert existing base64 text data to binary in the new column
    execute <<-SQL
      UPDATE blob_data 
      SET data_binary = decode(data, 'base64')
      WHERE data IS NOT NULL;
    SQL

    # Remove the old text column
    remove_column :blob_data, :data

    # Rename the new column to the original name
    rename_column :blob_data, :data_binary, :data

    # Add the not null constraint
    change_column_null :blob_data, :data, false
  end

  def down
    # Add a new text column
    add_column :blob_data, :data_text, :text

    # Convert binary data back to base64 text
    execute <<-SQL
      UPDATE blob_data 
      SET data_text = encode(data, 'base64')
      WHERE data IS NOT NULL;
    SQL

    # Remove the binary column
    remove_column :blob_data, :data

    # Rename the text column back to the original name
    rename_column :blob_data, :data_text, :data

    # Add the not null constraint
    change_column_null :blob_data, :data, false
  end
end