class CreateFields < ActiveRecord::Migration[8.1]
  def change
    create_table :fields do |t|
      t.references :problem_type, null: false, foreign_key: true
      t.string :key
      t.string :label
      t.string :data_type
      t.text :options
      t.boolean :required
      t.boolean :derived

      t.timestamps
    end
  end
end
