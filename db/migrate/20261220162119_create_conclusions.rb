class CreateConclusions < ActiveRecord::Migration[8.1]
  def change
    create_table :conclusions do |t|
      t.references :rule, null: false, foreign_key: true
      t.string :kind
      t.string :field_key
      t.string :value
      t.text :text

      t.timestamps
    end
  end
end
