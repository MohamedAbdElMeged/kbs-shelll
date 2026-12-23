# Built-in validation: system conclusions vs. the expert's decisions.
class ValidationsController < ApplicationController
  def index
    @organizations = Organization.order(:name)
  end

  def show
    @organization = Organization.find(params[:organization_id])
    cases = Consultation.evaluated.joins(:problem_type).where(problem_types: { organization_id: @organization.id })
                        .includes(:problem_type).order(created_at: :desc)
    @metrics = ValidationMetrics.new(cases.to_a)
  end
end
