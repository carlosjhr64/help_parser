# frozen_string_literal: true

module HelpParser
  # :reek:IrresponsibleModule
  # rubocop:disable-next Metrics/ClassLength
  class Completion
    # :reek:UncommunicativeVariableName
    def initialize(hash, specs)
      @hash = hash
      @specs = specs
      @cache = NoDupHash.new
      usage or diagnose if @specs.key?(USAGE)
      pad
      return unless @specs.key?(TYPES)

      k2t = types
      handle_argf(k2t) if k2t.detect { |_, v| v == 'ARGF' }
    end

    # Prepare ARGV for ARGF.
    # :reek:TooManyStatements
    # :reek:UncommunicativeVariableName
    def handle_argf(k2t)
      files = @hash.select { |k, _| k2t[k] == 'ARGF' }.map { |_, v| v }.flatten
      e = files.reject { File.exist? it }.join(', ')
      raise UsageError, MSG[NOT_EXIST, e] unless e.empty?

      ARGV.replace files
    end

    # Which usage does the user's command options match?
    # :reek:NestedIterators
    # :reek:TooManyStatements
    # :reek:UncommunicativeVariableName
    # rubocop:disable-next Metrics/MethodLength, Naming/PredicateMethod
    def usage
      @specs[USAGE].each do |cmd|
        i = matches(cmd)
        raise NoMatch unless @hash.size == i

        @cache.each { |k, v| @hash[k] = v } # Variables
        return true # Good! Found matching usage.
      rescue NoMatch
        next
      ensure
        @cache.clear
      end
      false # Bad! Did not match any of the expected usage.
    end

    # Diagnose user's usage.
    # :reek:NestedIterators
    # :reek:TooManyStatements
    # rubocop:disable-next Metrics/AbcSize, Metrics/MethodLength
    def diagnose
      dict = {}
      @specs.each do |section, list|
        next if RESERVED.include? section

        list.flatten.select { it[0] == '-' }.each do |key_type|
          key_type.scan(/\w+/) do |key|
            dict[key] = true
            break
          end
        end
      end
      typos = @hash.keys.select { it.is_a?(String) && !dict[it] }
      raise UsageError, MSG[UNRECOGNIZED, typos] unless typos.empty?

      raise UsageError, MATCH_USAGE
    end

    # :reek:DuplicateMethodCall
    # :reek:NestedIterators
    # :reek:TooManyStatements
    # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity
    # rubocop:disable Metrics/MethodLength
    def types
      t2r = HelpParser.t2r(@specs)
      k2t = HelpParser.k2t(@specs)
      @hash.each do |key, value|
        next unless key.is_a?(String) && (type = k2t[key])

        regex = t2r[type]
        case value
        when String
          unless value =~ regex
            raise UsageError, "--#{key}=#{value} !~ #{type}=#{regex.inspect}"
          end
        when Array
          value.each do |string|
            unless string =~ regex
              raise UsageError,
                    "--#{key}=#{string} !~ #{type}=#{regex.inspect}"
            end
          end
        else
          raise UsageError, "--#{key} !~ #{type}=#{regex.inspect}"
        end
      end
      k2t
    end
    # rubocop:enable Metrics/AbcSize, Metrics/CyclomaticComplexity
    # rubocop:enable Metrics/MethodLength

    # :reek:DuplicateMethodCall
    # :reek:NestedIterators
    # :reek:NilCheck
    # :reek:TooManyStatements
    # :reek:UncommunicativeVariableName
    # rubocop:disable Metrics/AbcSize, Metrics/BlockLength
    # rubocop:disable Metrics/CyclomaticComplexity, Metrics/MethodLength
    # rubocop:disable Metrics/PerceivedComplexity
    def pad
      # Synonyms and defaults:
      @specs.each do |section, options|
        next if RESERVED.any? { section == it }

        options.each do |words|
          next unless words.size > 1

          first = words[0]
          second = words[1]
          default = words[2]
          raise SoftwareError, MSG[UNEXPECTED, words] unless first[0] == '-'

          if second[0] == '-'
            i = second.index('=') || 0
            short = first[1]
            long = second[2..(i - 1)]
            if @hash.key?(short)
              raise UsageError, MSG[REDUNDANT, short, long] if @hash.key?(long)

              @hash[long] = default.nil? || default
            elsif (value = @hash[long])
              @hash[short] = true
              if value == true && !default.nil?
                @hash.delete(long) # ArgvHash reset
                @hash[long] = default
              end
            end
          else
            i = first.index('=') || 0
            long = first[2..(i - 1)]
            default = second
            value = @hash[long]
            if value == true
              @hash.delete(long) # ArgvHash reset
              @hash[long] = default
            end
          end
        end
      end
    end
    # rubocop:enable Metrics/AbcSize, Metrics/BlockLength
    # rubocop:enable Metrics/CyclomaticComplexity, Metrics/MethodLength
    # rubocop:enable Metrics/PerceivedComplexity

    # :reek:DuplicateMethodCall
    # :reek:NestedIterators
    # :reek:NilCheck
    # :reek:TooManyStatements
    # :reek:UncommunicativeParameterName
    # :reek:UncommunicativeVariableName
    # rubocop:disable Metrics/AbcSize, Metrics/BlockLength
    # rubocop:disable Metrics/CyclomaticComplexity, Metrics/MethodLength
    # rubocop:disable Metrics/PerceivedComplexity, Naming/MethodParameterName
    def matches(cmd, i = 0)
      keys = @hash.keys
      cmd.each do |token|
        if token.is_a?(Array)
          begin
            i = matches(token, i)
          rescue NoMatch
            # OK, NEVERMIND!
          end
          next
        elsif (m = FLAG_GROUP.match token)
          group = m[:k]
          plus = m[:p]
          key = keys[i]
          raise NoMatch unless key.is_a? String

          # rubocop:disable-next Style/MultilineBlockChain
          list = @specs[group].flatten.select do |f|
            f[0] == '-'
          end.map { |f| F2K[f] }
          raise NoMatch unless list.include?(key)

          unless plus.nil?
            loop do
              key = keys[i + 1]
              break unless key.is_a?(String) && list.include?(key)

              i += 1
            end
          end
        elsif (m = VARIABLE.match(token))
          key = keys[i]
          raise NoMatch unless key.is_a?(Integer)

          variable = m[:k]
          plus = m[:p]
          if plus.nil?
            @cache[variable] = @hash[key]
          else
            strings = []
            strings.push @hash[key]
            loop do
              key = keys[i + 1]
              break unless key.is_a?(Integer)

              strings.push @hash[key]
              i += 1
            end
            @cache[variable] = strings
          end
        else # literal
          key = keys[i]
          raise NoMatch if key.nil? || @hash[key] != token
        end
        i += 1
      end
      i
    end
    # rubocop:enable Metrics/AbcSize, Metrics/BlockLength
    # rubocop:enable Metrics/CyclomaticComplexity, Metrics/MethodLength
    # rubocop:enable Metrics/PerceivedComplexity, Naming/MethodParameterName
  end
end
