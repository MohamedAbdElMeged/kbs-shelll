# Consultation screen: the user describes a case, the engine answers (Lecture 1, slide 2).
class ConsultationsController < ApplicationController
  before_action :set_consultation, only: %i[show update evaluate]

  def index
    @filter = params[:evaluation]
    scope = Consultation.includes(problem_type: :organization).order(created_at: :desc)
    scope = scope.evaluated if @filter == "evaluated"
    scope = scope.not_evaluated if @filter == "pending"
    @consultations = scope.limit(50)
  end

  def new
    @organizations = Organization.includes(:problem_types).order(:name)
    @problem_type = ProblemType.find_by(id: params[:problem_type_id])
  end

  def create
    @problem_type = ProblemType.find(params[:problem_type_id])
    @consultation = @problem_type.consultations.create!(inputs: input_params(@problem_type), title: params[:title].presence)
    @consultation.evaluate!
    redirect_to @consultation
  end

  def show; end

  # Used for both: filling missing fields, and answering an "ask" (stage 2).
  def update
    merged = (@consultation.inputs || {}).merge(input_params(@consultation.problem_type))
    @consultation.update!(inputs: merged)
    @consultation.evaluate!
    redirect_to @consultation
  end

  # Expert's verdict on the system's conclusion (validation).
  def evaluate
    return redirect_to @consultation, alert: "لا يمكن تقييم استشارة لم تكتمل." unless @consultation.validatable?

    attrs = params.expect(consultation: %i[expert_verdict expert_decision expert_note])
    if @consultation.update(attrs.merge(validated_at: Time.current))
      redirect_to @consultation, notice: "تم حفظ تقييم الخبير.", status: :see_other
    else
      @editing_validation = true
      render :show, status: :unprocessable_content
    end
  end

  private

  def set_consultation
    @consultation = Consultation.includes(problem_type: [ :organization, :fields, { rules: :document } ]).find(params[:id])
  end

  # Only fields the user is allowed to enter; derived fields come from the rules.
  def input_params(problem_type)
    keys = problem_type.input_fields.map(&:key)
    return {} if params[:inputs].blank?

    params.require(:inputs).permit(*keys).to_h
  end
end
