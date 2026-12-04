# frozen_string_literal: true

# :reek:IrresponsibleModule
module HelpParser
  # :reek:UncommunicativeVariableName
  # rubocop:disable-next Metrics/MethodLength
  def self.map(*names, map:)
    names.each do |name|
      Options.instance_eval do
        define_method(name) do
          v = @hash[name.to_s] and (if v.is_a?(Array)
                                      v.map(&map)
                                    else
                                      v.method(map).call
                                    end)
        end
      end
    end
  end

  def self.integer(*names)  = HelpParser.map(*names, map: :to_i)
  def self.float(*names)    = HelpParser.map(*names, map: :to_f)
  def self.rational(*names) = HelpParser.map(*names, map: :to_r)

  # :reek:TooManyStatements
  # :reek:UncommunicativeVariableName
  # rubocop:disable-next Metrics/MethodLength
  def self.split(*names, sep:, map:)
    names.each do |name|
      Options.instance_eval do
        define_method(name) do
          v = @hash[name.to_s] and (if v.is_a?(Array)
                                      v.map { it.split(sep).map(&map) }
                                    else
                                      v.split(sep).map(&map)
                                    end)
        end
      end
    end
  end

  def self.csv(*names) = HelpParser.split(*names, sep: ',', map: :strip)
end
