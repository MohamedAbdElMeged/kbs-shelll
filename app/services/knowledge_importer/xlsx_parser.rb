require "roo"

# Reads an Excel workbook into { "sheet" => [ Row(number, values_by_header) ] }.
# Other parsers (PDF, LLM, ...) only need to answer #parse with the same shape.
class KnowledgeImporter
  class XlsxParser
    Row = Struct.new(:number, :values, keyword_init: true) do
      def [](key) = values[key]
    end

    def initialize(path)
      @path = path
    end

    def parse
      book = Roo::Excelx.new(@path.to_s, extension: :xlsx)
      book.sheets.to_h { |name| [ name.to_s.strip, rows_of(book.sheet(name)) ] }
    end

    private

    def rows_of(sheet)
      return { headers: [], rows: [] } if sheet.first_row.nil?

      first = sheet.first_row
      headers = sheet.row(first).map { |h| h.to_s.strip.downcase }
      rows = ((first + 1)..sheet.last_row).filter_map do |n|
        cells = sheet.row(n).map { |c| clean(c) }
        next if cells.all?(&:nil?)

        Row.new(number: n, values: headers.zip(cells).to_h)
      end
      { headers: headers, rows: rows }
    end

    # Every cell becomes a trimmed String, or nil when empty.
    def clean(cell)
      value = case cell
      when Float then cell == cell.to_i ? cell.to_i.to_s : cell.to_s
      when nil then nil
      else cell.to_s
      end
      value&.strip.presence
    end
  end
end
