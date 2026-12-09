# frozen_string_literal: true

# Request validation and transformation. Declares each accepted key, coerces it,
# and drops anything undeclared:
#
#   required(:amount).decimal
#   optional(:description).string max_length: 255
#
# `output` is the coerced, symbol-keyed hash a service receives.
class ApplicationInput
  include ActiveModel::Validations

  DECIMAL_FORMAT = /\A-?\d+(\.\d+)?\z/.freeze

  class FieldBuilder
    def initialize(input_class, name, required:)
      @input_class = input_class
      @name = name.to_s
      @required = required
    end

    [:string, :integer, :decimal, :boolean].each do |type|
      define_method(type) do |**options|
        @input_class.fields = @input_class.fields.merge(
          @name => { type: type, required: @required, options: options },
        )
      end
    end

    def array_of_strings(**options)
      @input_class.fields = @input_class.fields.merge(
        @name => { type: :array_of_strings, required: @required, options: options },
      )
    end
  end

  class_attribute :fields, instance_writer: false, default: {}

  def self.required(name)
    FieldBuilder.new(self, name, required: true)
  end

  def self.optional(name)
    FieldBuilder.new(self, name, required: false)
  end

  validate :validate_fields

  def initialize(params = {})
    @raw = normalize(params)
    @coerced = {}
  end

  def output
    raise ActiveRecord::RecordInvalid, self unless valid?

    @coerced.symbolize_keys
  end

  # ActiveRecord::RecordInvalid reads `record.errors`.
  def self.i18n_scope
    :activemodel
  end

  private def normalize(params)
    params = params.to_unsafe_h if params.respond_to?(:to_unsafe_h)
    params.is_a?(Hash) ? params.stringify_keys : {}
  end

  private def validate_fields
    @coerced = {}
    fields.each { |name, spec| validate_field(name, spec) }
  end

  private def validate_field(name, spec)
    value = coerce(spec[:type], @raw[name])
    return validate_missing(name, spec) if missing?(@raw[name], value)
    return errors.add(name, "must be a valid #{spec[:type].to_s.tr("_", " ")}") if value.nil?

    validate_options(name, value, spec[:options])
    @coerced[name] = value
  end

  # "   " is present as sent but strips to "", which callers must not receive.
  private def missing?(raw, value)
    blank_value?(raw) || (!value.nil? && blank_value?(value))
  end

  private def blank_value?(value)
    value.nil? || (value.respond_to?(:empty?) && value.empty?)
  end

  private def validate_missing(name, spec)
    errors.add(name, "can't be blank") if spec[:required]
  end

  private def validate_options(name, value, options)
    if options[:max_length] && value.to_s.length > options[:max_length]
      errors.add(name, "is too long (maximum is #{options[:max_length]} characters)")
    end
    return unless options[:in]&.exclude?(value)

    errors.add(name, "must be one of: #{options[:in].join(", ")}")
  end

  private def coerce(type, value)
    case type
    when :string then value.is_a?(String) ? value.strip : nil
    when :integer then coerce_integer(value)
    when :decimal then coerce_decimal(value)
    when :boolean then coerce_boolean(value)
    when :array_of_strings then coerce_array_of_strings(value)
    end
  end

  private def coerce_integer(value)
    return value if value.is_a?(Integer)

    Integer(value, 10, exception: false) if value.is_a?(String)
  end

  # Floats go through to_s so 10.1 stays 10.1 rather than 10.0999...
  private def coerce_decimal(value)
    string = value.is_a?(Numeric) ? value.to_s : value
    return unless string.is_a?(String) && string.strip.match?(DECIMAL_FORMAT)

    BigDecimal(string.strip)
  end

  private def coerce_boolean(value)
    return true if [true, "true", "1", 1].include?(value)

    false if [false, "false", "0", 0].include?(value)
  end

  private def coerce_array_of_strings(value)
    list = value.is_a?(String) ? value.split(",") : value
    return unless list.is_a?(Array) && list.all? { |item| item.is_a?(String) }

    list.map(&:strip).reject(&:empty?).uniq.presence
  end
end
