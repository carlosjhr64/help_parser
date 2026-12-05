# frozen_string_literal: true

module HelpParser
  # :reek:IrresponsibleModule
  class Options
    include Enumerable

    def each(&) = @hash.each(&)

    # :reek:DuplicateMethodCall
    # :reek:UncommunicativeVariableName
    # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity
    # rubocop:disable Metrics/MethodLength, Metrics/PerceivedComplexity
    def initialize(version, help, argv)
      @hash = ParseArgv.new(argv).to_h
      if version && VSN.any? { @hash.key? it }
        # -v or --version
        raise VersionException, String(version)
      end

      if help
        help = String(help)
        if HLP.any? { @hash.key? it }
          Validate.new(help) if HLP.all? { @hash.key? it }
          raise HelpException, help
        end
        specs = ParseHelp.new(help).specs
        Completion.new(@hash, specs)
        if (exclusive = specs[EXCLUSIVE])
          exclusive.each do |x|
            count = x.count { @hash.key? it }
            raise HelpParser::UsageError, MSG[EXCLUSIVE_KEYS, *x] if count > 1
          end
        end
        if (inclusive = specs[INCLUSIVE])
          inclusive.each do |i|
            count = i.count { @hash.key? it }
            unless count.zero? || count == i.length
              raise HelpParser::UsageError, MSG[INCLUSIVE_KEYS, *i]
            end
          end
        end
        if (conditional = specs[CONDITIONAL])
          conditional.each do |c|
            if @hash.key?(c[0]) && !c.all? { @hash.key? it }
              raise HelpParser::UsageError, MSG[CONDITIONAL_KEYS, *c]
            end
          end
        end
      end
      $VERBOSE = true if @hash[VRBS] == true
      $DEBUG = true if @hash[DBG] == true
    end
    # rubocop:enable Metrics/AbcSize, Metrics/CyclomaticComplexity
    # rubocop:enable Metrics/MethodLength, Metrics/PerceivedComplexity

    def store(key, value)
      @hash.store(key, value)
    end

    # :reek:UncommunicativeParameterName
    # rubocop:disable Naming/MethodParameterName
    def [](k)
      @hash[k]
    end

    # :reek:BooleanParameter
    # :reek:UncommunicativeParameterName
    def respond_to_missing?(m, include_all = false)
      m[-1] == '!' ? super : true
    end

    # :reek:NilCheck
    # :reek:UncommunicativeParameterName
    def method_missing(m, *args, &block)
      super unless respond_to_missing?(m)
      unless args.empty? && block.nil?
        raise ArgumentError, 'expected neither args nor block'
      end

      m[-1] == '?' ? @hash.key?(m[0..-2].to_s) : @hash[m.to_s]
    end
    # rubocop:enable Naming/MethodParameterName
  end
end
