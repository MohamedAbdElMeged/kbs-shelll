class AllowNullDocumentOnRulesAndFacts < ActiveRecord::Migration[8.1]
  def change
    change_column_null :rules, :document_id, true
    change_column_null :facts, :document_id, true
  end
end
