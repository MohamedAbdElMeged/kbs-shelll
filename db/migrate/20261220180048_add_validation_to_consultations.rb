class AddValidationToConsultations < ActiveRecord::Migration[8.1]
  def change
    add_column :consultations, :title, :string
    add_column :consultations, :expert_verdict, :string
    add_column :consultations, :expert_decision, :text
    add_column :consultations, :expert_note, :text
    add_column :consultations, :validated_at, :datetime
  end
end
