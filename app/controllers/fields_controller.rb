# Field definitions of a problem type. They generate the consultation form and are referenced by rules.
class FieldsController < ApplicationController
  before_action :set_problem_type, only: %i[new create]
  before_action :set_field, only: %i[edit update destroy]

  def new
    @field = @problem_type.fields.new(data_type: "text", required: false, derived: false)
  end

  def edit
    @problem_type = @field.problem_type
  end

  def create
    @field = @problem_type.fields.new(field_params)
    if @field.save
      redirect_to @problem_type, notice: "تمت إضافة الحقل."
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    @problem_type = @field.problem_type
    old_key = @field.key
    if @field.update(field_params)
      flash[:alert] = key_warning(old_key, "تغيير") if old_key != @field.key && affected(old_key).any?
      redirect_to @problem_type, notice: "تم تحديث الحقل.", status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    problem_type = @field.problem_type
    used = affected(@field.key)
    codes = used.map(&:code)
    @field.destroy!
    flash[:alert] = "تنبيه: كان المفتاح مستخدماً في القواعد #{codes.join('، ')}. راجعها لأنها لم تعد تجد هذا الحقل." if codes.any?
    redirect_to problem_type, notice: "تم حذف الحقل.", status: :see_other
  end

  private

  def set_problem_type = @problem_type = ProblemType.find(params[:problem_type_id])
  def set_field = @field = Field.find(params[:id])
  def affected(key) = @field.rules_using(key)

  def key_warning(old_key, verb)
    "تنبيه: #{verb} المفتاح #{old_key} قد يكسر القواعد التي تستخدمه (#{affected(old_key).map(&:code).join('، ')}). حدّثها لتستخدم المفتاح الجديد."
  end

  def field_params
    permitted = params.expect(field: %i[key label data_type options required derived])
    permitted[:options] = nil unless permitted[:data_type] == "select"
    permitted
  end
end
