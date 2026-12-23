# Problem types of one organization (the units the expert models: fields + rules).
class ProblemTypesController < ApplicationController
  before_action :set_organization, only: %i[new create]
  before_action :set_problem_type, only: %i[show edit update destroy]

  def show
    @organization = @problem_type.organization
    @fields = @problem_type.fields.sort_by(&:id)
    @rules = @problem_type.rules.includes(:conditions, :conclusions).order(:id)
  end

  def new
    @problem_type = @organization.problem_types.new
  end

  def edit
    @organization = @problem_type.organization
  end

  def create
    @problem_type = @organization.problem_types.new(problem_type_params)
    if @problem_type.save
      redirect_to @problem_type, notice: "تمت إضافة نوع المشكلة. أضف الآن حقوله وقواعده."
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @organization = @problem_type.organization
    if @problem_type.update(problem_type_params)
      redirect_to @problem_type, notice: "تم تحديث نوع المشكلة.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    org = @problem_type.organization
    @problem_type.destroy!
    redirect_to org, notice: "تم حذف نوع المشكلة.", status: :see_other
  end

  private

  def set_organization = @organization = Organization.find(params[:organization_id])
  def set_problem_type = @problem_type = ProblemType.find(params[:id])
  def problem_type_params = params.expect(problem_type: %i[name description])
end
