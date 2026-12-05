# frozen_string_literal: true

# Options parsing based on your help text.
module HelpParser
  # Validates help text syntax, usage specs, flag clumps, and types.
  class Validate < ParseHelp
    BRACKET_DELTA = { '[' => 1, ']' => -1 }.freeze
    OPTION_SPECS = [SHORT, LONG, SHORT_LONG, SHORT_LONG_DEFAULT].freeze
    USAGE_TOKENS = [FLAG, LITERAL, VARIABLE, FLAG_GROUP].freeze

    def initialize(help)
      super
      UsageCheck.new(specs).call
      TypeCheck.new(specs).call if specs.key?(TYPES)
    end

    private

    def check_empty_spec(comment)
      raise HelpError, EXTRANEOUS_SPACES if comment.to_s.empty?
    end

    # :reek:FeatureEnvy
    def check_balanced_brackets(spec)
      balanced = spec.each_char.reduce(0) do |depth, char|
        next -1 if depth.negative?

        depth + BRACKET_DELTA.fetch(char, 0)
      end
      raise HelpError, MSG[UNBALANCED, spec] unless balanced.zero?
    end

    def add_spec(spec)
      validate_spec(spec)
      super
    end

    def validate_spec(spec)
      case section
      when USAGE then check_balanced_brackets(spec)
      when TYPES then check_pattern(TYPE_DEF, UNRECOGNIZED_TYPE, spec)
      when *FLAG_CLUMPS then check_pattern(X_DEF, UNRECOGNIZED_X, spec)
      else check_option_spec(spec)
      end
    end

    def check_pattern(pattern, message, spec)
      raise HelpError, MSG[message, spec] unless pattern.match?(spec)
    end

    def check_option_spec(spec)
      return if OPTION_SPECS.any? { it.match?(spec) }

      raise HelpError, MSG[UNRECOGNIZED_OPTION, spec]
    end
  end

  # Validates flag clumps, flag uniqueness, usage references, and sections.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Validate::UsageCheck
    USAGE_TOKENS = Validate::USAGE_TOKENS

    def self.record_clump(group, seen)
      key = group.sort.join(' ').to_sym
      if seen[key] || group.length != group.uniq.length
        raise HelpError, MSG[DUP_X, key]
      end

      seen[key] = true
    end

    def initialize(specs)
      @specs = specs
      @flags = defined_flags
      @groups = []
      @vars = {}
    end

    def self.check_unique(items, message)
      items.each_with_index do |item, index|
        raise HelpError, MSG[message, item] unless index == items.rindex(item)
      end
    end

    def call
      validate_usage_lines
      validate_clumps
      self.class.check_unique(@flags, DUP_FLAG)
      validate_usage_references
      validate_sections
    end

    private

    def defined_flags
      @specs.except(*RESERVED).values.flatten
            .select { it.start_with?('-') }.map { F2K[it] }
    end

    def validate_clump_entry(group, seen)
      self.class.record_clump(group, seen)
      group.each { check_defined_flag(it) }
    end

    def validate_clumps
      FLAG_CLUMPS.each { validate_clump(it) }
    end

    def check_defined_flag(flag)
      raise HelpError, MSG[UNSEEN_FLAG, flag] unless @flags.include?(flag)
    end

    def validate_usage_lines
      @specs[USAGE]&.each do |tokens|
        words = tokens.flatten.map { match_usage_token(it) }
        self.class.check_unique(words, DUP_WORD)
      end
    end

    def validate_clump(name)
      return unless (entries = @specs[name])

      seen = {}
      entries.each { validate_clump_entry(it, seen) }
    end

    def validate_usage_references
      @specs[USAGE]&.flatten&.each { record_usage_token(it) }
    end

    def validate_sections
      has_usage = @specs.key?(USAGE)
      @specs.each do |key, tokens|
        raise HelpError, MSG[MISSING_CASES, key] if tokens.empty?
        next if !has_usage || RESERVED.include?(key)
        raise HelpError, MSG[MISSING_USAGE, key] unless @groups.include?(key)
      end
    end

    def match_usage_token(token)
      USAGE_TOKENS.each do |pattern|
        match = pattern.match(token)
        return match[:k] if match
      end
      raise HelpError, MSG[UNRECOGNIZED_TOKEN, token]
    end

    def record_usage_token(token)
      if (match = VARIABLE.match(token))
        record_variable(*match.values_at(:k, :p))
      elsif (match = FLAG_GROUP.match(token))
        record_group(match[:k])
      end
    end

    def record_group(key)
      raise HelpError, MSG[UNDEFINED_SECTION, key] unless @specs[key]

      @groups.push(key)
    end

    def record_variable(key, plus)
      single = !plus
      if @vars.key?(key)
        unless @vars[key] == single
          raise HelpError, MSG[INCONSISTENT, "<#{key}>", "<#{key}>+"]
        end
      else
        @vars[key] = single
      end
    end
  end
  Validate.private_constant :UsageCheck

  # Validates type coverage and default values against type regexes.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Validate::TypeCheck
    def initialize(specs)
      @specs = specs
      @types = TypeMap.new(specs)
    end

    def call
      check_coverage
      check_defaults
    end

    private

    def check_coverage
      used = @types.key_types.values.uniq.sort
      defined = @types.regexes.keys.sort
      return if used == defined

      diff = (used | defined) - (used & defined)
      raise HelpError, MSG[UNCOMPLETED_TYPES, diff.join(',')]
    end

    def check_defaults
      @specs.except(*RESERVED).each_value do |tokens|
        tokens.each { check_default(*it.last(2)) if it.size >= 2 }
      end
    end

    def check_default(spec, default)
      long, type = spec.split('=', 2)
      return if default.start_with?('-') || !type

      regex = @types.regexes[type]
      return if regex.match?(default)

      raise HelpError, MSG[BAD_DEFAULT, long[2..], default, type, regex.inspect]
    end
  end
  Validate.private_constant :TypeCheck
end
