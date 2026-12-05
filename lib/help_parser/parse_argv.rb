# frozen_string_literal: true

module HelpParser
  # Parses command-line arguments into an ArgvHash.
  class ParseArgv
    STOP_FLAGS = %w[- --].freeze

    def to_h = @hash.to_h

    def initialize(argv)
      @hash = ArgvHash.new
      @index = 0
      parse(argv)
    end

    private

    def parse(argv)
      argv.each do |arg|
        if arg.start_with?('-')
          break if STOP_FLAGS.include?(arg)

          parse_flag(arg[1..])
        else
          add_positional(arg)
        end
      end
    end

    def add_positional(arg)
      @hash[@index] = arg
      @index += 1
    end

    def parse_flag(flag)
      if flag.start_with?('-')
        parse_long(flag[1..])
      else
        parse_short(flag)
      end
    end

    def parse_short(chars)
      chars.each_char { |char| @hash[char] = true }
    end

    def parse_long(spec)
      if spec.include?('=')
        key, value = spec.split('=', 2)
        @hash[key] = value
      else
        @hash[spec] = true
      end
    end
  end
end
