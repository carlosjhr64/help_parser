# frozen_string_literal: true

# :reek:IrresponsibleModule
module HelpParser
  # k2t is an acronym for the "key to type" mapping
  # :reek:TooManyStatements
  # :reek:UncommunicativeVariableName
  # rubocop:disable Metrics/AbcSize, Metrics/CyclomaticComplexity
  # rubocop:disable Metrics/MethodLength, Metrics/PerceivedComplexity
  def self.k2t(specs)
    k2t = NoDupHash.new
    # If specs section is not a RESERVED section, it's an options list.
    tokens = specs.select { |k, _| k == USAGE or !RESERVED.include?(k) }
                  # Tokens associating a key to a type.
                  .values.flatten.select { |v| v.include?('=') }
    tokens.each do |token|
      if (match = VARIABLE.match(token) || LONG.match(token))
        name = match[:k]
        type = match[:t]
        # rubocop:disable-next Lint/UnderscorePrefixedVariableName
        if (_ = k2t[name])
          raise HelpError, MSG[INCONSISTENT, name, type, _] unless type == _
        else
          k2t[name] = type
        end
      else
        # Expected these to be caught earlier...
        raise SoftwareError, MSG[UNEXPECTED, token]
      end
    end
    k2t
  end
  # rubocop:enable Metrics/AbcSize, Metrics/CyclomaticComplexity
  # rubocop:enable Metrics/MethodLength, Metrics/PerceivedComplexity

  # t2r is an acronym for "type to regexp"
  # :reek:TooManyStatements
  # rubocop:disable-next Metrics/MethodLength
  def self.t2r(specs)
    if (types = specs[TYPES])
      t2r = NoDupHash.new
      types.each do |pair|
        type, pattern = *pair
        begin
          t2r[type] = Regexp.new(pattern[1..-2])
        rescue StandardError
          raise HelpError, MSG[BAD_REGEX, type, pattern]
        end
      end
      return t2r
    end
    nil
  end
end
