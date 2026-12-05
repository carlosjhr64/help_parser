# frozen_string_literal: true

# Options parsing based on your help text.
module HelpParser
  # Matches usage, pads synonyms/defaults, checks types, and prepares ARGF.
  class Completion
    def initialize(hash, specs)
      @hash = hash
      @specs = specs
      Matcher.new(@hash, @specs).call if @specs.key?(USAGE)
      Padder.new(@hash, @specs).call
      TypeChecker.new(@hash, @specs).call if @specs.key?(TYPES)
    end
  end

  # Matches parsed argv keys against usage specs or diagnoses mismatches.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Completion::Matcher
    def initialize(hash, specs)
      @hash = hash
      @specs = specs
      @cache = NoDupHash.new
      @index = 0
    end

    def call
      return if @specs[USAGE].any? { try_usage(it) }

      diagnose
    end

    private

    def all_defined_flags
      @specs.except(*RESERVED).values.flatten
            .select { it.start_with?('-') }.map { F2K[it] }
    end

    def diagnose
      defined = all_defined_flags
      typos = @hash.keys.select { it.is_a?(String) && !defined.include?(it) }
      raise UsageError, MSG[UNRECOGNIZED, typos] unless typos.empty?

      raise UsageError, MATCH_USAGE
    end

    def commit_cache
      @cache.each { |key, val| @hash[key] = val }
    end

    def try_usage(cmd)
      @index = 0
      match_tokens(cmd)
      raise NoMatch unless @hash.size == @index

      commit_cache
    rescue NoMatch
      false
    ensure
      @cache.clear
    end

    def match_optional(subcmd)
      saved_index = @index
      saved_cache = @cache.dup
      match_tokens(subcmd)
    rescue NoMatch
      @index = saved_index
      @cache = saved_cache
    end

    def match_tokens(cmd)
      cmd.each do |token|
        if token.is_a?(Array)
          match_optional(token)
        else
          match_token(token)
          @index += 1
        end
      end
    end

    def section_flags(group)
      @specs[group].flatten.select { it.start_with?('-') }.map { F2K[it] }
    end

    def match_token(token)
      if (match = FLAG_GROUP.match(token))
        match_flag_group(match)
      elsif (match = VARIABLE.match(token))
        match_variable(match)
      else
        key = key_at
        raise NoMatch unless key && @hash[key] == token
      end
    end

    def match_flag_group(match)
      list = section_flags(match[:k])
      key = key_at
      raise NoMatch unless key.is_a?(String) && list.include?(key)

      advance_flags(list) if match[:p]
    end

    def key_at(offset = 0)
      @hash.keys[@index + offset]
    end

    def match_variable(match)
      key = key_at
      raise NoMatch unless key.is_a?(Integer)

      @cache[match[:k]] = match[:p] ? collect_args(key) : @hash[key]
    end

    def advance_flags(list)
      while (nxt = key_at(1)).is_a?(String) && list.include?(nxt)
        @index += 1
      end
    end

    def collect_args(first_key)
      strings = [@hash[first_key]]
      while (nxt = key_at(1)).is_a?(Integer)
        strings.push(@hash[nxt])
        @index += 1
      end
      strings
    end
  end
  Completion.private_constant :Matcher

  # Pads short/long flag synonyms and applies default values.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Completion::Padder
    def initialize(hash, specs)
      @hash = hash
      @specs = specs
    end

    def call
      @specs.except(*RESERVED).each_value do |options|
        options.each { pad_option(it) if it.size > 1 }
      end
    end

    private

    def pad_option(words)
      first, second, default = words
      raise SoftwareError, MSG[UNEXPECTED, words] unless first.start_with?('-')

      if second.start_with?('-')
        pad_pair(first[1], F2K[second], default)
      else
        apply_default(F2K[first], second)
      end
    end

    def apply_default(long, default)
      return unless @hash[long] == true

      @hash.delete(long)
      @hash[long] = default
    end

    def pad_pair(short, long, default)
      if @hash.key?(short)
        raise UsageError, MSG[REDUNDANT, short, long] if @hash.key?(long)

        @hash[long] = default || true
      elsif @hash[long]
        @hash[short] = true
        apply_default(long, default) if default
      end
    end
  end
  Completion.private_constant :Padder

  # Validates typed option values against regexes and prepares ARGV for ARGF.
  # rubocop:disable-next Style/ClassAndModuleChildren
  class Completion::TypeChecker
    def initialize(hash, specs)
      @hash = hash
      types = TypeMap.new(specs)
      @t2r = types.regexes
      @k2t = types.key_types
    end

    def call
      @hash.each do |key, value|
        check_value(key, value) if key.is_a?(String) && @k2t.key?(key)
      end
      handle_argf if @k2t.value?('ARGF')
    end

    private

    def check_value(key, value)
      case value
      when String then check_match(key, value)
      when Array then value.each { check_match(key, it) }
      else raise UsageError, type_error(key)
      end
    end

    def check_match(key, string)
      return if @t2r[@k2t[key]].match?(string)

      raise UsageError, type_error(key, string)
    end

    def type_error(key, string = nil)
      type = @k2t[key]
      label = string ? "--#{key}=#{string}" : "--#{key}"
      "#{label} !~ #{type}=#{@t2r[type].inspect}"
    end

    def handle_argf
      files = argf_files
      missing = files.reject { File.exist?(it) }.join(', ')
      raise UsageError, MSG[NOT_EXIST, missing] unless missing.empty?

      ARGV.replace(files)
    end

    def argf_files
      @hash.filter_map { |key, val| val if @k2t[key] == 'ARGF' }.flatten
    end
  end
  Completion.private_constant :TypeChecker
end
