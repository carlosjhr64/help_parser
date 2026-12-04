# frozen_string_literal: true

require_relative 'help_parser/constants'
require_relative 'help_parser/exceptions'
require_relative 'help_parser/aliases'
require_relative 'help_parser/parsea'
require_relative 'help_parser/parseu'
require_relative 'help_parser/parseh'
require_relative 'help_parser/k2t2r'
require_relative 'help_parser/completion'
require_relative 'help_parser/options'
require_relative 'help_parser/macros'

# :reek:IrresponsibleModule
module HelpParser
  VERSION = '9.0.261204'
  autoload :Validate, 'help_parser/validate'

  # :reek:UncommunicativeVariableName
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
# Requires:
# `ruby`
