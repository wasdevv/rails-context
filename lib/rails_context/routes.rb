# frozen_string_literal: true

module RailsContext
  class Routes
    def self.filter(text, terms)
      patterns = terms.flat_map { |t| [t, Inflector.pluralize(t), Inflector.singularize(t)] }.uniq
      regex = /\b(#{patterns.map { |p| Regexp.escape(p) }.join("|")})\b/
      stack = []
      out = []

      text.each_line do |raw|
        line = raw.rstrip
        stripped = line.strip
        next if stripped.empty? || stripped.start_with?("#") || stripped =~ /\.routes\.draw\b/

        indent = line[/\A */].size
        stack.pop while stack.any? && stack.last[:indent] >= indent
        next if stripped == "end"

        matched = stripped =~ regex
        if matched
          stack.each do |entry|
            next if entry[:emitted]

            out << entry[:line]
            entry[:emitted] = true
          end
          out << line
        end
        stack << { indent: indent, line: line, emitted: !!matched } if stripped.end_with?(" do")
      end
      out
    end

    def self.top_level(text)
      text.lines.map(&:rstrip).select { |l| l =~ /\A {2}\S/ }.map(&:strip)
          .reject { |l| l.start_with?("#") || l == "end" }
    end
  end
end
