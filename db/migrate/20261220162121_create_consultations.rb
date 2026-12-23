class CreateConsultations < ActiveRecord::Migration[8.1]
  def change
    create_table :consultations do |t|
      t.references :problem_type, null: false, foreign_key: true
      t.json :inputs
      t.json :result

      t.timestamps
    end
  end
end
