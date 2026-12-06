# Payloads written before actions were plain objects stored JSON attributes as encoded strings.
class Operations::JsonType < ActiveModel::Type::Value
  def type = :json

  private

  def cast_value(value)
    value.is_a?(String) ? JSON.parse(value) : value
  end
end
