# Facts of an organization: (subject, relation, object) triples such as (شركة, is_a, ربحية).
class FactsController < ApplicationController
  before_action :set_organization, only: %i[new create]
  before_action :set_fact, only: %i[edit update destroy approve]

  def new
    @fact = @organization.facts.new(relation: "is_a", source: "manual", status: "approved")
  end

  def edit
    @organization = @fact.organization
  end

  def create
    @fact = @organization.facts.new(fact_params.merge(source: "manual"))
    if @fact.save
      redirect_to @organization, notice: "تمت إضافة الحقيقة."
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @organization = @fact.organization
    if @fact.update(fact_params)
      redirect_to @organization, notice: "تم تحديث الحقيقة.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    org = @fact.organization
    @fact.destroy!
    redirect_back_or_to org, notice: "تم حذف الحقيقة.", status: :see_other
  end

  def approve
    @fact.update!(status: "approved")
    redirect_back_or_to @fact.organization, notice: "تم اعتماد الحقيقة.", status: :see_other
  end

  private

  def set_organization = @organization = Organization.find(params[:organization_id])
  def set_fact = @fact = Fact.find(params[:id])
  def fact_params = params.expect(fact: %i[subject relation object status])
end
