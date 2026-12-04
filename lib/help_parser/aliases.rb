# frozen_string_literal: true

module HelpParser
  # :reek:IrresponsibleModule
  # :reek:SubclassedFromCoreClass
  class NoDupHash < Hash
    # :reek:UncommunicativeParameterName
    # rubocop:disable-next Naming/MethodParameterName
    def []=(k, v)
      raise HelpError, MSG[DUP_KEY, k] if key?(k)

      super
    end
  end

  # :reek:IrresponsibleModule
  # :reek:SubclassedFromCoreClass
  class ArgvHash < Hash
    # :reek:UncommunicativeParameterName
    # rubocop:disable-next Naming/MethodParameterName
    def []=(k, v)
      raise UsageError, MSG[DUP_KEY, k] if key?(k)

      super
    end
  end
end
