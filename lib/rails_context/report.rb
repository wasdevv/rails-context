# frozen_string_literal: true

module RailsContext
  class Report
    MAX_BYTES = 4096

    def self.truncate(str)
      return str if str.bytesize <= MAX_BYTES

      "#{str.byteslice(0, MAX_BYTES - 80).scrub}\n… truncated at #{MAX_BYTES} bytes " \
        "(full dossier was #{str.bytesize} bytes — ask for fewer models)"
    end

    def initialize(root)
      @root = root
    end

    def render(args)
      sections = [header]
      if args.empty?
        sections << overview
      else
        seen = []
        args.each { |arg| sections << model_section(arg, seen) }
      end
      self.class.truncate(sections.compact.join("\n\n"))
    end

    private

    def header
      version = schema&.rails_version || gemfile_rails_version
      line = "# #{app_name}"
      line += " — Rails #{version}" if version
      gems = gem_list
      line += " · gems: #{gems.join(", ")}" unless gems.empty?
      return line if schema

      "#{line}\nnote: db/schema.rb not found — column info unavailable (structure.sql project?)"
    end

    def overview
      out = []
      if schema
        out << "tables:"
        schema.tables.each_value { |t| out << "  #{t.name} (#{t.columns.size} cols)" }
      end
      if routes_text
        top = Routes.top_level(routes_text)
        unless top.empty?
          out << "routes (top-level):"
          top.each { |l| out << "  #{l}" }
        end
      end
      out << ""
      out << "hint: `ctx Deal User` gives columns, associations, validations and routes per model"
      out.join("\n")
    end

    def model_section(arg, seen)
      table = schema && resolve_table(arg)
      if table
        return nil if seen.include?(table.name)

        seen << table.name
      end
      singular = Inflector.singularize(table ? table.name : Inflector.underscore(arg))
      model_path = File.join(@root, "app", "models", "#{singular}.rb")
      model = File.exist?(model_path) ? Models.parse(File.read(model_path)) : nil
      return not_found(arg) if table.nil? && model.nil?

      klass = model&.class_name || Inflector.camelize(singular)
      out = [table ? "## #{klass} (#{table.name})" : "## #{klass} (no table in db/schema.rb)"]
      out.concat(column_lines(table)) if table
      out.concat(model_lines(model)) if model
      out.concat(route_lines(singular))

      src = []
      src << "app/models/#{singular}.rb (#{model.line_count} lines)" if model
      src << "db/schema.rb" if table
      out << "  source: #{src.join(" · ")}"
      out.join("\n")
    end

    def column_lines(table)
      fks = schema.foreign_keys
                  .select { |fk| fk.from_table == table.name }
                  .to_h { |fk| [fk.column, fk] }
      cols = table.columns.reject { |c| %w[created_at updated_at].include?(c.name) && c.type == "datetime" }
      out = cols.map { |c| "  #{column_line(c, fks, table)}" }
      out << "  timestamps" if cols.size < table.columns.size

      composites = table.indexes.select { |i| i.columns.size > 1 }
      unless composites.empty?
        rendered = composites.map { |i| "[#{i.columns.join("+")}]#{i.unique ? " uniq" : ""}" }
        out << "  indexes: #{rendered.join(", ")}"
      end
      out
    end

    def column_line(col, fks, table)
      s = "#{col.name}:#{col.type}"
      s += "[]" if col.array
      s += "[#{col.limit}]" if col.limit
      s += "!" if col.null_false
      s += " =#{col.default}" if col.default
      fk = fks[col.name]
      s += " →#{fk.to_table}" if fk
      idx = table.indexes.find { |i| i.columns == [col.name] }
      if idx
        s += if idx.unique then " (uniq)"
             elsif idx.where then " (idx where #{idx.where})"
             else " (idx)"
             end
      end
      s
    end

    def model_lines(model)
      out = []
      Models::ASSOC_MACROS.each do |macro|
        group = model.associations.select { |a| a.macro == macro }
        out << "  #{macro}: #{group.map { |a| assoc_entry(a) }.join(", ")}" unless group.empty?
      end
      out << "  has_secure_password" if model.has_secure_password
      out << "  includes: #{model.includes.join(", ")}" unless model.includes.empty?
      unless model.validations.empty?
        rendered = model.validations.map { |name, kinds| "#{name} (#{kinds.join(", ")})" }
        out << "  validates: #{rendered.join(", ")}"
      end
      out << "  scopes: #{model.scopes.join(", ")}" unless model.scopes.empty?
      out << "  enums: #{model.enums.join(", ")}" unless model.enums.empty?
      out
    end

    def assoc_entry(assoc)
      opts = []
      opts << assoc.options["class_name"] if assoc.options["class_name"]
      opts << "through: #{assoc.options["through"]}" if assoc.options["through"]
      opts << "as: #{assoc.options["as"]}" if assoc.options["as"]
      opts << "fk: #{assoc.options["foreign_key"]}" if assoc.options["foreign_key"]
      opts << "dependent: #{assoc.options["dependent"]}" if assoc.options["dependent"]
      opts << "polymorphic" if assoc.options["polymorphic"] == "true"
      opts << "optional" if assoc.options["optional"] == "true"
      opts.empty? ? assoc.name : "#{assoc.name} (#{opts.join(", ")})"
    end

    def route_lines(singular)
      return [] unless routes_text

      lines = Routes.filter(routes_text, [singular])
      return [] if lines.empty?

      min = lines.map { |l| l[/\A */].size }.min
      ["  routes:"] + lines.map { |l| "    #{l[min..]}" }
    end

    def not_found(arg)
      under = Inflector.underscore(arg)
      available = schema ? schema.tables.keys : model_files
      similar = available.select { |t| t.include?(under) || under.include?(t) }
      list = (similar.any? ? similar : available).first(20)
      "## #{arg} — not found. Known: #{list.join(", ")}"
    end

    def resolve_table(arg)
      under = Inflector.underscore(arg)
      [under, Inflector.pluralize(under), Inflector.singularize(under)].each do |cand|
        return schema.tables[cand] if schema.tables.key?(cand)
      end
      key = schema.tables.keys.find { |t| t.include?(under) || under.include?(t) }
      key && schema.tables[key]
    end

    def model_files
      Dir[File.join(@root, "app", "models", "*.rb")].map { |f| File.basename(f, ".rb") }.sort
    end

    def schema
      return @schema if defined?(@schema)

      path = File.join(@root, "db", "schema.rb")
      @schema = File.exist?(path) ? Schema.parse(File.read(path)) : nil
    end

    def routes_text
      return @routes_text if defined?(@routes_text)

      path = File.join(@root, "config", "routes.rb")
      @routes_text = File.exist?(path) ? File.read(path) : nil
    end

    def app_name
      path = File.join(@root, "config", "application.rb")
      name = File.read(path)[/module (\w+)/, 1] if File.exist?(path)
      name || File.basename(File.expand_path(@root))
    end

    def gemfile_rails_version
      path = File.join(@root, "Gemfile")
      return nil unless File.exist?(path)

      File.read(path)[/gem ["']rails["'],\s*["']([^"']+)["']/, 1]
    end

    def gem_list
      path = File.join(@root, "Gemfile")
      return [] unless File.exist?(path)

      gems = []
      File.foreach(path) do |line|
        break if line =~ /^\s*group /

        name = line[/^\s*gem ["']([^"']+)["']/, 1]
        gems << name if name && name != "rails"
      end
      gems.first(12)
    end
  end
end
