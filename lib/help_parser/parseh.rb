# frozen_string_literal: true

# :reek:IrresponsibleModule
module HelpParser
  # :reek:BooleanParameter
  # :reek:ControlParameter
  # :reek:DuplicateMethodCall
  # :reek:TooManyStatements
  # rubocop:disable Metrics/AbcSize, Metrics/BlockLength
  # rubocop:disable Metrics/CyclomaticComplexity, Metrics/MethodLength
  # rubocop:disable Metrics/PerceivedComplexity
  def self.parseh(help, validate: false)
    specs = NoDupHash.new
    name = ''
    help.each_line do |line|
      line.chomp!
      next if line == ''

      if (md = SECTION_NAME.match(line))
        name = md[:name].downcase
        specs[name] = []
      else
        next if name == ''
        break if line[0] == '#'
        next unless line[0] == ' '

        spec, comment = line.split("\t", 2).map(&:strip)
        if spec.empty?
          raise HelpError, EXTRANEOUS_SPACES if validate && comment.to_s.empty?

          next
        end
        case name
        when USAGE
          Validate.balanced_brackets(spec.chars) if validate
          tokens = HelpParser.parseu(spec.chars)
          Validate.usage_tokens(tokens) if validate
          specs[USAGE].push tokens
        when TYPES
          if validate && !TYPE_DEF.match?(spec)
            raise HelpError, MSG[UNRECOGNIZED_TYPE, spec]
          end

          specs[TYPES].push spec.split(CSV)
        when *FLAG_CLUMPS # EXCLUSIVE,INCLUSIVE,CONDITIONAL,...
          if validate && !X_DEF.match?(spec)
            raise HelpError, MSG[UNRECOGNIZED_X, spec]
          end

          specs[name].push spec.split(CSV)
        else
          if validate &&
             [SHORT, LONG, SHORT_LONG, SHORT_LONG_DEFAULT].none? { it =~ spec }
            raise HelpError, MSG[UNRECOGNIZED_OPTION, spec]
          end

          specs[name].push spec.split(CSV)
        end
      end
    end
    if validate
      Validate.usage_specs(specs)
      if (t2r = HelpParser.t2r(specs))
        k2t = HelpParser.k2t(specs)
        Validate.k2t2r(specs, k2t, t2r)
      end
    end
    specs
  end
  # rubocop:enable Metrics/AbcSize, Metrics/BlockLength
  # rubocop:enable Metrics/CyclomaticComplexity, Metrics/MethodLength
  # rubocop:enable Metrics/PerceivedComplexity
end
