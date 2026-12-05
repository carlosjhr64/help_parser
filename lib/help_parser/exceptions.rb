# frozen_string_literal: true

module HelpParser
  # Base exception carrying an exit status and formatted output behavior.
  class HelpParserException < StandardError
    EXIT_CODE = 1

    def exit
      if @code.positive?
        REDTTY[message]
      else
        $stdout.puts message
      end
      Kernel.exit @code
    end

    # Must give message.
    def initialize(message)
      @code = self.class::EXIT_CODE
      super
    end
  end

  # Raised when version output is requested.
  class VersionException < HelpParserException
    EXIT_CODE = 0
  end

  # Raised when help output is requested.
  class HelpException < HelpParserException
    EXIT_CODE = 0
  end

  # Raised on invalid command-line usage.
  class UsageError < HelpParserException
    EXIT_CODE = EX_USAGE
  end

  # Raised on internal errors that should not happen.
  class SoftwareError < HelpParserException
    EXIT_CODE = EX_SOFTWARE
  end

  # Raised internally to short-circuit failed usage matching.
  class NoMatch < HelpParserException
    EXIT_CODE = EX_SOFTWARE

    # Forces its own message.
    def initialize
      super(NO_MATCH)
    end
  end

  # Raised on invalid help specification.
  class HelpError < HelpParserException
    EXIT_CODE = EX_CONFIG
  end
end
