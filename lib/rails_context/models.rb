# frozen_string_literal: true

module RailsContext
  class Models
    Association = Struct.new(:macro, :name, :options, keyword_init: true)
    Model = Struct.new(:class_name, :associations, :validations, :scopes, :enums,
                       :has_secure_password, :includes, :line_count, keyword_init: true)

    ASSOC_MACROS = %w[belongs_to has_one has_many has_and_belongs_to_many].freeze
    OPTION_KEYS = %w[class_name through as foreign_key dependent polymorphic optional].freeze
    NON_VALIDATORS = %w[allow_nil allow_blank on if unless message].freeze

    def self.parse(text)
      model = Model.new(associations: [], validations: [], scopes: [], enums: [],
                        includes: [], has_secure_password: false,
                        line_count: text.lines.count)

      join_continuations(text.lines).each do |line|
        case line
        when /\Aclass (\w+)\b/
          model.class_name = ::Regexp.last_match(1)
        when /\A(#{ASSOC_MACROS.join("|")}) :(\w+)(.*)\z/
          macro, name, rest = ::Regexp.last_match(1), ::Regexp.last_match(2), ::Regexp.last_match(3)
          options = {}
          OPTION_KEYS.each do |key|
            value = rest[/\b#{key}: (:?[\w"]+)/, 1]
            options[key] = value.delete(':"') if value
          end
          model.associations << Association.new(macro: macro, name: name, options: options)
        when /\Ahas_secure_password\b/
          model.has_secure_password = true
        when /\Ainclude ([\w:]+)/
          model.includes << ::Regexp.last_match(1)
        when /\Avalidates :(\w+),(.*)\z/
          attr_name, rest = ::Regexp.last_match(1), ::Regexp.last_match(2)
          kinds = rest.gsub(/\{[^{}]*\}/, "").scan(/(\w+):/).flatten - NON_VALIDATORS
          model.validations << [attr_name, kinds]
        when /\Ascope :(\w+)/
          model.scopes << ::Regexp.last_match(1)
        when /\Aenum[ (]:?(\w+)/
          model.enums << ::Regexp.last_match(1)
        end
      end
      model
    end

    def self.join_continuations(lines)
      out = []
      buffer = nil
      lines.each do |raw|
        piece = raw.strip
        buffer = buffer ? "#{buffer} #{piece}" : piece
        if buffer.end_with?(",")
          next
        else
          out << buffer
          buffer = nil
        end
      end
      out << buffer if buffer
      out
    end
  end
end
