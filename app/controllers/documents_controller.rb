# Knowledge documents: uploaded workbooks that become draft knowledge awaiting the expert's approval.
class DocumentsController < ApplicationController
  before_action :set_organization, only: %i[index new create]
  before_action :set_document, only: %i[download approve_all]

  def index
    @documents = @organization.documents.with_attached_file.order(created_at: :desc)
  end

  def new; end

  def create
    upload = params.dig(:document, :file)
    if upload.blank?
      flash.now[:alert] = "اختر ملف Excel (.xlsx) أولًا."
      return render :new, status: :unprocessable_content
    end

    document = @organization.documents.new(filename: upload.original_filename, status: "failed")
    document.file.attach(upload)
    document.save!
    KnowledgeImporter.call(document)

    if document.status == "processed"
      redirect_to @organization, notice: summary_message(document)
    else
      redirect_to organization_documents_path(@organization), alert: "فشل استيراد «#{document.filename}» ولم يُحفظ أي شيء. راجع الأخطاء أدناه."
    end
  end

  def download
    redirect_to rails_blob_path(@document.file, disposition: "attachment")
  end

  # Approves every draft rule and fact that came from this document.
  def approve_all
    n = 0
    Document.transaction do
      n += @document.rules.draft.update_all(status: "approved", updated_at: Time.current)
      n += @document.facts.draft.update_all(status: "approved", updated_at: Time.current)
    end
    redirect_back_or_to @document.organization, notice: "تم اعتماد #{n} عنصرًا من «#{@document.filename}».", status: :see_other
  end

  private

  def set_organization = @organization = Organization.find(params[:organization_id])
  def set_document = @document = Document.find(params[:id])

  def summary_message(document)
    s = document.summary
    parts = "#{s['rules']} قواعد، #{s['facts']} حقائق، #{s['fields']} حقول، #{s['problem_types']} أنواع مشاكل جديدة"
    msg = "تم استيراد «#{document.filename}» كمسودات بانتظار اعتمادك: #{parts}."
    msg += " (#{s['warnings'].size} تنبيهات)" if s["warnings"].present?
    msg
  end
end
