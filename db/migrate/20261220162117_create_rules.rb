class CreateRules < ActiveRecord::Migration[8.1]
  def change
    create_table :rules do |t|
      t.references :problem_type, null: false, foreign_key: true
      t.string :code
      t.text :description
      t.string :source
      t.string :status
      t.references :document, null: false, foreign_key: true

      t.timestamps
    end
  end
end
