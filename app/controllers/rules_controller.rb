# The rule editor: IF conditions THEN conclusions, entered by the expert (knowledge acquisition).
class RulesController < ApplicationController
  before_action :set_problem_type, only: %i[new create]
  before_action :set_rule, only: %i[edit update destroy approve]

  def new
    @rule = @problem_type.rules.new(source: "manual", status: "approved")
  end

  def edit
    @problem_type = @rule.problem_type
  end

  def create
    @rule = @problem_type.rules.new(rule_params.merge(source: "manual"))
    if @rule.save
      redirect_to @problem_type, notice: "تمت إضافة القاعدة #{@rule.code}."
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @problem_type = @rule.problem_type
    if @rule.update(rule_params)
      redirect_to @problem_type, notice: "تم تحديث القاعدة #{@rule.code}.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    problem_type = @rule.problem_type
    @rule.destroy!
    redirect_back_or_to problem_type, notice: "تم حذف القاعدة.", status: :see_other
  end

  def approve
    @rule.update!(status: "approved")
    redirect_back_or_to @rule.problem_type, notice: "تم اعتماد القاعدة #{@rule.code}.", status: :see_other
  end

  private

  def set_problem_type = @problem_type = ProblemType.find(params[:problem_type_id])
  def set_rule = @rule = Rule.find(params[:id])

  def rule_params
    params.require(:rule).permit(
      :code, :description, :status,
      conditions_attributes: %i[id field_key operator value _destroy],
      conclusions_attributes: %i[id kind field_key value text _destroy]
    )
  end
end
