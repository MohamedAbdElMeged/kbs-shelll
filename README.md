# Expert System Shell (KBS Shell)

**ملخص بالعربية:** هذا المشروع غلاف نظام خبير عام (Expert System Shell) لمقرر تقنية المعرفة. المعرفة (الحقول والحقائق والقواعد) بيانات منفصلة عن محرك الاستدلال، فيمكن استخدامها في أي مؤسسة. دراسة الحالة هي دعم المستوى الثاني لمنصة العقود الإيجارية، والمؤسسة الثانية (عمادة القبول والتسجيل في جامعة افتراضية) تثبت أن الغلاف عام. تُدخل المعرفة يدويًا أو برفع ملف Excel، وتبقى مسودة حتى يعتمدها الخبير، ثم يشخّص النظام الحالات ويشرح استنتاجه (How/Why)، ويمكن التحقق من أدائه بمقارنته بقرارات الخبير (الاعتمادية والتغطية).
**للتشغيل:** `docker compose up --build` ثم افتح http://localhost:3000

---

## What it is

A generic **Expert System Shell** built for the Knowledge Technology course (Rails 8, Hotwire, Tailwind, Arabic RTL UI, SQLite).
The shell contains no domain knowledge. Fields, facts and rules are rows in the database, edited by an expert, and a domain-independent inference engine reasons over them.

Two organizations are seeded:

| Organization | Knowledge acquired by | Purpose |
|---|---|---|
| **منصة العقود الإيجارية - دعم المستوى الثاني** (case study) | Manual entry (knowledge editor) | Level-2 application support for a rental-contracts platform: 2 problem types, 11 rules, 5 facts |
| **عمادة القبول والتسجيل - جامعة افتراضية** | Excel document upload (`KnowledgeImporter`) | Fictional university registrar ("why can't a student register a course"): 1 problem type, 6 rules, 5 facts. Shows the shell is generic |

All examples are generic and anonymized. They contain no real organization data.

## How to run

### Option 1: Docker (one command)

```bash
docker compose up --build
```

Open <http://localhost:3000>. The container prepares the SQLite database, loads the seeds (both organizations with approved knowledge, plus 10 expert-validated cases) and starts Rails and the Tailwind watcher. No `RAILS_MASTER_KEY` is needed. The database lives in the `kbs_storage` volume. Use `docker compose down -v` to reset it.

### Option 2: local Ruby (3.4.4)

```bash
bin/setup      # installs gems, prepares the database and loads db/seeds.rb
bin/dev        # Rails + Tailwind watcher on http://localhost:3000
```

`bin/rails db:seed` can be re-run at any time: it rebuilds both organizations and the seeded validation cases.

### Tests

```bash
bin/rails test
```

## Architecture

The knowledge base is separated from the inference engine (Lecture 1, slide 2). The engine (`app/services/inference_engine.rb`) knows nothing about any organization.

```mermaid
flowchart LR
  A[Knowledge editor<br/>manual entry] --> D[(Drafts)]
  B[Document upload<br/>Excel template] --> I[KnowledgeImporter<br/>one transaction] --> D
  D --> E{Expert approval}
  E -->|approved| K[(Knowledge base<br/>fields, facts, rules)]
  K --> N[Inference engine<br/>forward chaining]
  U[User case<br/>consultation form] --> N
  N --> R[Consultation result<br/>diagnosis, actions]
  N --> X[Explanation<br/>How trace, Why for asks]
  R --> V[Expert verdict]
  V --> M[Validation<br/>reliability, coverage]
  M -.->|rules to revise, gaps| A
```

Main ideas:

- **Knowledge as data.** `Field` (a frame slot: key, type, options, required, derived), `Fact` (subject, relation, object triples) and `Rule` (conditions AND-ed, then conclusions).
- **Forward chaining with refraction.** The engine loops over approved rules until a full pass fires nothing new. Each rule fires at most once.
- **Chaining through `assert`.** A conclusion of kind `assert` writes a derived field into working memory, and later rules can use it. Example: rule C1 asserts `entity_category`, then R5 to R9 use it. In the university base, U1 asserts `enrollment_state` and U2 uses it.
- **`is_a` inheritance over facts.** The operator `is_a` walks the semantic network transitively. Adding the fact "شركة مساهمة is_a شركة" makes it a for-profit entity with no new rule.
- **Two-stage consultation.** A conclusion of kind `ask` makes the engine request a missing value, and the result is `awaiting_input`. The answer is merged into the inputs and the engine runs again.
- **Explanation.** *How*: the trace of fired rules with each condition against its actual value and the rule's source (manual, or the uploaded document's filename). *Why*: each question shows the rule that asked it.
- **Draft to approved workflow.** Uploaded knowledge is saved as `draft`. The engine only reads `approved` rules and facts, so the expert stays in control.
- **Validation.** For a completed or no-conclusion case, the expert records whether the system matched their decision. Reliability = matches among cases with a conclusion / cases with a conclusion. Coverage = cases with a conclusion / evaluated cases. Cases with no conclusion are knowledge gaps. The page also lists the rules fired in mismatched cases.

## Mapping to the course

| Concept | Lecture / slide | Where in the code |
|---|---|---|
| Knowledge base + inference engine as separate parts | L1 s2 | `app/models/{field,fact,rule,condition,conclusion}.rb`, `app/services/inference_engine.rb` |
| Production rules (IF/THEN) | L4 s3 | `Rule`, `Condition`, `Conclusion`; rule editor `app/views/rules/` |
| Forward chaining | L4 s6 | `InferenceEngine#run` (loop, refraction, `assert` chaining) |
| Semantic network, inheritance | L4 s8 | `Fact` (`is_a` triples), `InferenceEngine#is_a?`, is_a tree on the organization page |
| Frames (slots with types and constraints) | L4 s11 | `Field` (data type, options, required, derived), generated consultation form (`consultations/_fields`) |
| Explanation facility (How / Why) | L4 s16 | trace in `InferenceEngine#record`, `consultations/show.html.erb` (How, and Why for asks) |
| Validation: reliability, completeness | L4 s21 to s24 | `app/services/validation_metrics.rb`, `ValidationsController`, `consultations#evaluate` |
| CommonKADS: models and roles | L5 | Organization model = organization, problem type and fields = task, rules and facts = knowledge model, expert and user = agents (editor vs consultation screens) |
| Documented knowledge sources | L6 s5 | Excel template and sample workbook (`public/knowledge_template.xlsx`, `samples/`) |
| Knowledge acquisition methods (manual and semi-automatic) | L6 s14 | Knowledge editor (manual) vs. document upload (semi-automatic) |
| Computer-based acquisition tools | L6 s17 to s18 | `app/services/knowledge_importer.rb`, `DocumentsController`, draft review and approval on the organization page |

## Demo scenarios

Seeded data is loaded, so start at <http://localhost:3000>. Use **استشارة جديدة** (new consultation) and pick the problem type.

1. **Missing required field.** Org *منصة العقود الإيجارية - دعم المستوى الثاني*, problem type "تعذّر تحميل نسخة العقد". Leave `contract_number` empty and submit. The result is "بيانات ناقصة" with the field highlighted. Fill it in and continue.
2. **Two independent rules (R1 + R2).** Same problem type: contract number `C-1`, parties status `warning`, financial status `warning`, terms `success`. Both R1 and R2 fire. Open the How trace.
3. **Chaining + ask.** Problem type "تعذّر إضافة منشأة كطرف في العقد": fill the required fields, `entity_type = شركة`, leave `script_result` empty. C1 asserts `entity_category = ربحية`, R5 fires and asks for the script result (open "لماذا تسألني؟" for Why). Answer `منتهي` and R7 fires. The How trace shows C1, R5, R7.
4. **`is_a` inheritance.** Organization page, "حقيقة جديدة": `شركة مساهمة` / `is_a` / `شركة`, then approve it. Add "شركة مساهمة" as an option of the `entity_type` field (edit the field, one option per line). Consult with `entity_type = شركة مساهمة`: C1 fires through two `is_a` hops with no new rule.
5. **Upload the university workbook to a new organization.**
   1. Create an organization (for example "جامعة تجريبية").
   2. Click **رفع مستند معرفة** and upload `samples/university_registration_kb.xlsx` (also served at `/knowledge_template.xlsx` as an empty template).
   3. You are redirected to the organization page with a summary. The 6 rules and 5 facts are under **بانتظار الاعتماد** (the engine ignores them). Check how the rules read ("إذا ... فإن ...").
   4. Consult before approving: student status `موقوف` gives "لا يوجد استنتاج".
   5. Click **اعتماد كل مسودات هذا المستند**. Consult again with `student_status = موقوف`: U1 fires, asserts `enrollment_state`, then U2 fires. The How trace shows the source document's filename.
   6. A broken file (for example an unknown `field_key`) is rejected as a whole, with the sheet and row in the error and nothing saved.
6. **Validation.** Open a result and fill **تقييم الخبير** (match or mismatch plus the expert's decision), then open **التحقق** in the top menu. For the seeded cases of *منصة العقود الإيجارية* you see the number of cases, reliability, coverage, per-problem-type figures, the rules fired in mismatches and the case table. To save your own cases for the seeds: `bin/rails kbs:export_validation` writes `db/seeds/validation_cases.yml`, and `bin/rails db:seed` recreates them on the current knowledge base.

## Upload template format

Template: [`public/knowledge_template.xlsx`](public/knowledge_template.xlsx) (README sheet plus the six sheets below, header in row 1, sheet names exact). A filled example: [`samples/university_registration_kb.xlsx`](samples/university_registration_kb.xlsx).

| Sheet | Columns |
|---|---|
| `problem_types` | `name`, `description` |
| `fields` | `problem_type`, `key`, `label`, `data_type` (text / number / select / boolean), `options` (separated by `\|`), `required`, `derived` |
| `facts` | `subject`, `relation`, `object` |
| `rules` | `problem_type`, `code`, `description` |
| `conditions` | `problem_type`, `rule_code`, `field_key`, `operator` (eq / not_eq / in / not_in / present / blank / is_a), `value` (`in` values separated by a comma) |
| `conclusions` | `problem_type`, `rule_code`, `kind` (diagnosis / action / assert / ask), `field_key`, `value`, `text` |

Booleans accept true/false/1/0/yes/no/نعم/لا. The import runs in one transaction: any error rolls everything back and the document is marked failed with Arabic messages naming the sheet and row. Existing problem types are reused by name (a file can add rules to an existing problem type), existing fields are kept with a warning, and duplicate facts are skipped.

## Seed data and files

| Path | What |
|---|---|
| `db/seeds.rb` | Rental platform (manual), university (via `KnowledgeImporter`, then approved), then the validation cases. Idempotent |
| `db/seeds/university_registration_kb.xlsx` | The workbook imported by the seeds (a copy is kept as the test fixture) |
| `db/seeds/validation_cases.yml` | Expert-validated cases, written by `bin/rails kbs:export_validation` |
| `docker-compose.yml`, `Dockerfile.dev` | One-command development run (the root `Dockerfile` is the production image) |
