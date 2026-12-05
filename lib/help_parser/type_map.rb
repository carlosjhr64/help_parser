# frozen_string_literal: true

module HelpParser
  # Maps option/variable keys to type names and type names to compiled regexes.
  class TypeMap
    attr_reader :key_types, :regexes

    def self.record_key_type(map, token)
      match = VARIABLE.match(token) || LONG.match(token)
      raise SoftwareError, MSG[UNEXPECTED, token] unless match

      name, type = match.values_at(:k, :t)
      return map[name] = type unless (existing = map[name])

      raise HelpError, MSG[INCONSISTENT, name, type, existing] unless
        type == existing
    end

    def self.compile_regex(type, pattern)
      Regexp.new(pattern[1..-2])
    rescue StandardError
      raise HelpError, MSG[BAD_REGEX, type, pattern]
    end

    def initialize(specs)
      @specs = specs
      @regexes = build_regexes
      @key_types = build_key_types
    end

    private

    def build_key_types
      typed_tokens.each_with_object(NoDupHash.new) do |token, map|
        self.class.record_key_type(map, token)
      end
    end

    def build_regexes
      types = @specs[TYPES]
      return unless types

      types.each_with_object(NoDupHash.new) do |(type, pattern), map|
        map[type] = self.class.compile_regex(type, pattern)
      end
    end

    def typed_tokens
      @specs.select { |key, _| key == USAGE || !RESERVED.include?(key) }
            .values.flatten.select { it.include?('=') }
    end
  end
end
