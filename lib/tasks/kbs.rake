namespace :kbs do
  desc "Write every consultation with an expert verdict to db/seeds/validation_cases.yml (no ids)"
  task export_validation: :environment do
    cases = Consultation.evaluated.includes(problem_type: :organization).order(:id).map do |c|
      {
        "organization" => c.problem_type.organization.name,
        "problem_type" => c.problem_type.name,
        "title" => c.title,
        "inputs" => (c.inputs || {}).to_h,
        "expert_verdict" => c.expert_verdict,
        "expert_decision" => c.expert_decision,
        "expert_note" => c.expert_note
      }
    end
    path = Rails.root.join("db/seeds/validation_cases.yml")
    File.write(path, cases.to_yaml(line_width: -1))
    puts "Exported #{cases.size} validation cases to #{path.relative_path_from(Rails.root)}"
  end
end
