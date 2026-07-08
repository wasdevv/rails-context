# frozen_string_literal: true

module RailsContext
  class Schema
    Column = Struct.new(:name, :type, :null_false, :limit, :default, :array, keyword_init: true)
    Index = Struct.new(:columns, :name, :unique, :where, keyword_init: true)
    Table = Struct.new(:name, :columns, :indexes, keyword_init: true)
    ForeignKey = Struct.new(:from_table, :to_table, :column, :on_delete, keyword_init: true)

    attr_reader :rails_version, :tables, :foreign_keys

    def self.parse(text)
      new(text)
    end

    def initialize(text)
      @rails_version = text[/ActiveRecord::Schema\[([\d.]+)\]/, 1]
      @tables = {}
      @foreign_keys = []
      current = nil

      text.each_line do |raw|
        line = raw.strip
        if (name = line[/\Acreate_table "([^"]+)"/, 1])
          current = Table.new(name: name, columns: [], indexes: [])
          @tables[name] = current
        elsif current && line == "end"
          current = nil
        elsif current && (m = line.match(/\At\.index \[([^\]]*)\](.*)\z/))
          rest = m[2]
          current.indexes << Index.new(
            columns: m[1].scan(/"([^"]+)"/).flatten,
            name: rest[/name: "([^"]+)"/, 1],
            unique: rest.include?("unique: true"),
            where: rest[/where: "(.*?)"/, 1]
          )
        elsif current && (m = line.match(/\At\.(\w+) "([^"]+)"(.*)\z/))
          type, col, rest = m.captures
          current.columns << Column.new(
            name: col, type: type,
            null_false: rest.include?("null: false"),
            limit: rest[/limit: (\d+)/, 1]&.to_i,
            default: rest[/default: (\[\]|"[^"]*"|[-\w.]+)/, 1],
            array: rest.include?("array: true")
          )
        elsif (m = line.match(/\Aadd_foreign_key "([^"]+)", "([^"]+)"(.*)\z/))
          rest = m[3]
          @foreign_keys << ForeignKey.new(
            from_table: m[1], to_table: m[2],
            column: rest[/column: "([^"]+)"/, 1] || "#{Inflector.singularize(m[2])}_id",
            on_delete: rest[/on_delete: :(\w+)/, 1]
          )
        end
      end
    end
  end
end
