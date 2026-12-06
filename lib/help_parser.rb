# frozen_string_literal: true

require_relative 'help_parser/constants'
require_relative 'help_parser/exceptions'
require_relative 'help_parser/aliases'
require_relative 'help_parser/parse_argv'
require_relative 'help_parser/parse_help'
require_relative 'help_parser/type_map'
require_relative 'help_parser/completion'
require_relative 'help_parser/options'
require_relative 'help_parser/macros'

# HelpParser namespace for library
module HelpParser
  VERSION = '10.0.261206'
  autoload :Validate, 'help_parser/validate'

  # :reek:UncommunicativeVariableName e is standard
  def self.[](
    version = nil,
    help    = nil,
    argv    = [File.basename($PROGRAM_NAME)] + ARGV
  )
    Options.new(version, help, argv)
  rescue HelpParserException => e
    e.exit
  end
end
