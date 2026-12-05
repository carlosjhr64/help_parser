# frozen_string_literal: true

module HelpParser
  # Hash that raises HelpError on duplicate key assignment.
  # :reek:SubclassedFromCoreClass
  class NoDupHash < Hash
    def []=(key, value)
      raise HelpError, MSG[DUP_KEY, key] if key?(key)

      super
    end
  end

  # Hash that raises UsageError on duplicate key assignment.
  # :reek:SubclassedFromCoreClass
  class ArgvHash < Hash
    def []=(key, value)
      raise UsageError, MSG[DUP_KEY, key] if key?(key)

      super
    end
  end
end
