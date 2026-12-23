class AddImportColumnsToDocuments < ActiveRecord::Migration[8.1]
  def change
    add_column :documents, :filename, :string
    add_column :documents, :summary, :json
    add_column :documents, :errors_list, :json
  end
end
