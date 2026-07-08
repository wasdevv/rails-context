# frozen_string_literal: true

module RailsContext
  module Inflector
    module_function

    def underscore(str)
      str.gsub("::", "/")
         .gsub(/([A-Z]+)([A-Z][a-z])/, '\1_\2')
         .gsub(/([a-z\d])([A-Z])/, '\1_\2')
         .downcase
    end

    def camelize(str)
      str.split("_").map(&:capitalize).join
    end

    def pluralize(word)
      case word
      when /(s|x|z|ch|sh)$/ then "#{word}es"
      when /[^aeiou]y$/ then word.sub(/y$/, "ies")
      else "#{word}s"
      end
    end

    def singularize(word)
      case word
      when /ies$/ then word.sub(/ies$/, "y")
      when /(ss|us|x|z|ch|sh)es$/ then word.sub(/es$/, "")
      when /ss$/ then word
      when /s$/ then word.sub(/s$/, "")
      else word
      end
    end
  end
end
