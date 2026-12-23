# Semi-automatic knowledge acquisition (Lecture 6): turns an uploaded workbook into DRAFT knowledge.
# Everything runs in ONE transaction; any error rolls it all back and the document is marked failed.
class KnowledgeImporter
  PARSERS = { ".xlsx" => XlsxParser }.freeze

  SHEET_HEADERS = {
    "problem_types" => %w[name],
    "fields" => %w[problem_type key label data_type],
    "facts" => %w[subject relation object],
    "rules" => %w[problem_type code],
    "conditions" => %w[problem_type rule_code field_key operator],
    "conclusions" => %w[problem_type rule_code kind]
  }.freeze

  TRUE_WORDS = %w[true 1 yes نعم].freeze
  FALSE_WORDS = %w[false 0 no لا].freeze

  class ImportError < StandardError; end

  def self.call(document) = new(document).call

  def initialize(document)
    @document = document
    @org = document.organization
    @errors = []
    @warnings = []
    @counts = Hash.new(0)
  end

  # Returns the document; its status is "processed" or "failed".
  def call
    sheets = read_sheets
    if sheets
      ActiveRecord::Base.transaction do
        import(sheets)
        raise ActiveRecord::Rollback if @errors.any?
      end
    end
    finish
  rescue StandardError => e
    @errors << "تعذّر استيراد الملف: #{e.message}"
    finish
  end

  private

  # ---------- reading ----------

  def read_sheets
    ext = File.extname(@document.filename.to_s).downcase
    parser = PARSERS[ext]
    return fail_with("صيغة الملف #{ext.presence || 'غير معروفة'} غير مدعومة. المدعوم: #{PARSERS.keys.join('، ')}") unless parser

    sheets = @document.file.open { |f| parser.new(f.path).parse }
    unless sheets.keys.intersect?(SHEET_HEADERS.keys)
      return fail_with("الملف لا يحتوي أي ورقة معروفة (#{SHEET_HEADERS.keys.join('، ')}). استخدم القالب المرفق.")
    end

    sheets
  rescue StandardError => e
    fail_with("تعذّر قراءة الملف: #{e.message}")
  end

  def fail_with(message)
    @errors << message
    nil
  end

  def rows(sheets, name)
    sheet = sheets[name]
    return [] unless sheet

    missing = SHEET_HEADERS.fetch(name) - sheet[:headers]
    if missing.any?
      @errors << "#{name}: الأعمدة التالية مفقودة: #{missing.join('، ')}"
      return []
    end
    sheet[:rows]
  end

  def err(sheet, row, message) = @errors << "#{sheet}، الصف #{row.number}: #{message}"

  # ---------- importing ----------

  def import(sheets)
    @problem_types = {}  # name => ProblemType
    @field_keys = Hash.new { |h, k| h[k] = Set.new }  # problem_type id => keys
    @rules = {}          # [problem type id, code] => Rule (unsaved)
    @rule_rows = {}      # same key => Row

    import_problem_types(rows(sheets, "problem_types"))
    import_fields(rows(sheets, "fields"))
    import_facts(rows(sheets, "facts"))
    build_rules(rows(sheets, "rules"))
    attach_conditions(rows(sheets, "conditions"))
    attach_conclusions(rows(sheets, "conclusions"))
    save_rules
  end

  def import_problem_types(rows)
    rows.each do |row|
      name = row["name"]
      next err("problem_types", row, "اسم نوع المشكلة مطلوب") unless name

      pt = @org.problem_types.find_by(name: name)
      unless pt
        pt = @org.problem_types.create!(name: name, description: row["description"])
        @counts[:problem_types] += 1
      end
      @problem_types[name] = pt
    end
  end

  # Problem type named in a row: from this file, or an existing one in the organization.
  def problem_type_for(sheet, row)
    name = row["problem_type"]
    return err(sheet, row, "نوع المشكلة مطلوب") && nil unless name

    @problem_types[name] ||= @org.problem_types.find_by(name: name)
    @problem_types[name] || (err(sheet, row, "نوع المشكلة «#{name}» غير معرّف") && nil)
  end

  def known_keys(pt) = @field_keys[pt.id].merge(pt.fields.pluck(:key)) # existing + created in this file

  def import_fields(rows)
    rows.each do |row|
      pt = problem_type_for("fields", row) or next
      key = row["key"]
      if known_keys(pt).include?(key)
        @warnings << "fields، الصف #{row.number}: الحقل #{key} موجود مسبقًا في «#{pt.name}» فتم الإبقاء عليه."
        next
      end

      required = to_bool("fields", row, "required")
      derived = to_bool("fields", row, "derived")
      next if required.nil? || derived.nil?

      field = pt.fields.build(key: key, label: row["label"], data_type: row["data_type"],
                              options: row["options"].to_s.split("|").map(&:strip).reject(&:empty?).join("\n").presence,
                              required: required, derived: derived)
      if field.save
        @field_keys[pt.id] << key
        @counts[:fields] += 1
      else
        err("fields", row, field.errors.full_messages.to_sentence)
      end
    end
  end

  # true/false/1/0/yes/no/نعم/لا; blank means false. Returns nil (and records an error) when unreadable.
  def to_bool(sheet, row, column)
    raw = row[column]
    return false if raw.nil?

    word = raw.downcase
    return true if TRUE_WORDS.include?(word)
    return false if FALSE_WORDS.include?(word)

    err(sheet, row, "قيمة #{column} غير صالحة «#{raw}» (المسموح: true/false)")
    nil
  end

  def import_facts(rows)
    seen = @org.facts.pluck(:subject, :relation, :object).to_set
    rows.each do |row|
      triple = [ row["subject"], row["relation"], row["object"] ]
      next err("facts", row, "الموضوع والعلاقة والقيمة مطلوبة") if triple.any?(&:nil?)

      if seen.include?(triple)
        @counts[:facts_skipped] += 1
        next
      end
      fact = @org.facts.build(subject: triple[0], relation: triple[1], object: triple[2],
                              source: "document", status: "draft", document: @document)
      if fact.save
        seen << triple
        @counts[:facts] += 1
      else
        err("facts", row, fact.errors.full_messages.to_sentence)
      end
    end
  end

  def build_rules(rows)
    rows.each do |row|
      pt = problem_type_for("rules", row) or next
      code = row["code"]
      next err("rules", row, "رمز القاعدة مطلوب") unless code

      key = [ pt.id, code ]
      if pt.rules.exists?(code: code) || @rules.key?(key)
        err("rules", row, "رمز القاعدة #{code} موجود مسبقًا في «#{pt.name}»")
        next
      end
      @rules[key] = pt.rules.build(code: code, description: row["description"], source: "document",
                                   status: "draft", document: @document)
      @rule_rows[key] = row
    end
  end

  def rule_for(sheet, row)
    pt = problem_type_for(sheet, row) or return
    rule = @rules[[ pt.id, row["rule_code"] ]]
    return [ pt, rule ] if rule

    err(sheet, row, "القاعدة #{row['rule_code'].inspect} غير معرّفة في ورقة rules")
    nil
  end

  def check_field_key(sheet, row, pt)
    key = row["field_key"]
    return true if key && known_keys(pt).include?(key)

    err(sheet, row, "الحقل #{key} غير معرّف في «#{pt.name}»")
    false
  end

  def attach_conditions(rows)
    rows.each do |row|
      pt, rule = rule_for("conditions", row)
      next unless rule && check_field_key("conditions", row, pt)

      c = rule.conditions.build(field_key: row["field_key"], operator: row["operator"], value: row["value"])
      err("conditions", row, c.errors.full_messages.to_sentence) unless c.valid?
    end
  end

  def attach_conclusions(rows)
    rows.each do |row|
      pt, rule = rule_for("conclusions", row)
      next unless rule
      next if row["field_key"] && !check_field_key("conclusions", row, pt)

      c = rule.conclusions.build(kind: row["kind"], field_key: row["field_key"], value: row["value"], text: row["text"])
      err("conclusions", row, c.errors.full_messages.to_sentence) unless c.valid?
    end
  end

  def save_rules
    @rules.each do |key, rule|
      row = @rule_rows[key]
      err("rules", row, "القاعدة #{rule.code} بلا نتائج (conclusions)") if rule.conclusions.empty?
      err("rules", row, "القاعدة #{rule.code} بلا شروط (conditions)") if rule.conditions.empty?
      next if rule.conclusions.empty? || rule.conditions.empty?

      if rule.save
        @counts[:rules] += 1
      else
        err("rules", row, rule.errors.full_messages.to_sentence)
      end
    end
  end

  # ---------- result ----------

  def finish
    summary = { problem_types: @counts[:problem_types], fields: @counts[:fields], facts: @counts[:facts],
                rules: @counts[:rules], facts_skipped: @counts[:facts_skipped], warnings: @warnings }
    failed = @errors.any?
    @document.update!(status: failed ? "failed" : "processed",
                      summary: failed ? nil : summary,
                      errors_list: failed ? @errors : [])
    @document
  end
end
