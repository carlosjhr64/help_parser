# frozen_string_literal: true

# Option value conversion macros for HelpParser::Options.
module HelpParser
  def self.integer(*names) = map(*names, map: :to_i)

  def self.map(*names, map:)
    define_converter(names, &map)
  end

  def self.float(*names)    = map(*names, map: :to_f)
  def self.rational(*names) = map(*names, map: :to_r)

  def self.define_converter(names, &convert)
    names.each do |name|
      Options.define_method(name) do
        value = @hash[name.to_s]
        value.is_a?(Array) ? value.map(&convert) : value && convert.call(value)
      end
    end
  end
  private_class_method :define_converter

  def self.split(*names, sep:, map:)
    define_converter(names) { it.split(sep).map(&map) }
  end

  def self.csv(*names) = split(*names, sep: ',', map: :strip)
end
