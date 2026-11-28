require "json"
require "yaml"

module Serializer
  def self.restore(blob)
    Marshal.load(blob)
  end

  def self.config(text)
    YAML.load(text)
  end

  def self.config_safe(text)
    YAML.safe_load(text, permitted_classes: [Date])
  end

  def self.parse(text)
    JSON.parse(text)
  end
end
