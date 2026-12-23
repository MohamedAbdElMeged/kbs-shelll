class CreateProblemTypes < ActiveRecord::Migration[8.1]
  def change
    create_table :problem_types do |t|
      t.references :organization, null: false, foreign_key: true
      t.string :name
      t.text :description

      t.timestamps
    end
  end
end
