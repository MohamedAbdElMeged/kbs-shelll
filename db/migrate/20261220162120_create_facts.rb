class CreateFacts < ActiveRecord::Migration[8.1]
  def change
    create_table :facts do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :subject
      t.string :relation
      t.string :object
      t.string :source
      t.string :status
      t.references :document, null: false, foreign_key: true

      t.timestamps
    end
  end
end
