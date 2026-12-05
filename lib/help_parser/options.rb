# frozen_string_literal: true

module HelpParser
  # Parsed command-line options with hash-like and method-style access.
  class Options
    def [](key) = @hash[key]

    def []=(key, value)
      @hash[key] = value
    end

    # :reek:BooleanParameter
    def respond_to_missing?(name, include_all = false)
      name.end_with?('!') ? super : true
    end

    def method_missing(name, *args)
      super unless respond_to_missing?(name)
      if args.any? || block_given?
        raise ArgumentError, 'expected neither args nor block'
      end

      key = name.to_s
      key.end_with?('?') ? @hash.key?(key.chop) : @hash[key]
    end

    def to_h = @hash

    def initialize(version, help, argv)
      @hash = ParseArgv.new(argv).to_h
      check_version(version) if version
      apply_help(String(help)) if help
      $VERBOSE = true if @hash[VRBS] == true
      $DEBUG = true if @hash[DBG] == true
    end

    private

    def check_version(version)
      return unless VSN.any? { @hash.key? it }

      raise VersionException, String(version)
    end

    def check_help(help)
      case HLP.count { @hash.key? it }
      when 0 then return
      when HLP.length then Validate.new(help)
      end

      raise HelpException, help
    end

    def apply_help(help)
      check_help(help)
      specs = ParseHelp.new(help).specs
      Completion.new(@hash, specs)
      check_clumps(specs)
    end

    def check_exclusive(groups)
      groups&.each do |keys|
        next if keys.count { @hash.key? it } <= 1

        raise UsageError, MSG[EXCLUSIVE_KEYS, *keys]
      end
    end

    def check_clumps(specs)
      check_exclusive(specs[EXCLUSIVE])
      check_inclusive(specs[INCLUSIVE])
      check_conditional(specs[CONDITIONAL])
    end

    def check_inclusive(groups)
      groups&.each do |keys|
        count = keys.count { @hash.key? it }
        next if count.zero? || count == keys.length

        raise UsageError, MSG[INCLUSIVE_KEYS, *keys]
      end
    end

    def check_conditional(groups)
      groups&.each do |keys|
        next unless @hash.key?(keys.first)
        next if keys.all? { @hash.key? it }

        raise UsageError, MSG[CONDITIONAL_KEYS, *keys]
      end
    end
  end
end
