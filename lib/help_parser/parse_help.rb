# frozen_string_literal: true

module HelpParser
  # Parses a help text string into a section-keyed NoDupHash of specs.
  class ParseHelp
    USAGE_SCAN = /\[|\]|[^ \[\]]+/

    attr_reader :specs

    def initialize(help)
      @specs = NoDupHash.new
      @section = ''
      parse(help)
    end

    private

    attr_reader :section

    def parse(help)
      help.each_line do |line|
        stripped = line.chomp
        next if stripped.empty?
        break if process_line(stripped) == :stop
      end
    end

    def process_line(line)
      if (match = SECTION_NAME.match(line))
        @section = match[:name].downcase
        @specs[@section] = []
      elsif !@section.empty?
        return :stop if line.start_with?('#')

        parse_indented(line) if line.start_with?(' ')
      end
    end

    def check_empty_spec(_comment) = nil

    def parse_indented(line)
      spec, comment = line.split("\t", 2).map(&:strip)
      if spec.empty?
        check_empty_spec(comment)
      else
        add_spec(spec)
      end
    end

    def add_spec(spec)
      entry =
        @section == USAGE ? parse_usage(spec.scan(USAGE_SCAN)) : spec.split(CSV)
      @specs[@section].push(entry)
    end

    def parse_usage(tokens)
      result = []
      while (token = tokens.shift)
        result.push(case token
                    when ']' then return result
                    when '[' then parse_usage(tokens)
                    else token
                    end)
      end
      result
    end
  end
end
