# frozen_string_literal: true

# JSON response formatting. Subclasses override `format`; `options[:use]`
# picks an alternative format method.
class ApiOutput
  attr_reader :options

  def self.root_key
    :data
  end

  def self.array(models, **options)
    ArrayOutput.new(models, **options, item_output: self)
  end

  def initialize(object, options = {})
    @object = object
    @options = options
    @options[:status] = Rack::Utils.status_code(@options[:status] || 200)
  end

  def root_json
    return error_format.root_json if error?

    { self.class.root_key.to_s => as_json }
  end

  def as_json(*args)
    send(@options[:use] || :format).as_json(*args)
  end

  def status
    error? ? error_format.status : @options[:status]
  end

  def format
    @object.as_json
  end

  def error?
    @object.respond_to?(:errors) && @object.errors.any?
  end

  def error_format
    ErrorOutput.new(@object)
  end

  private def money(amount)
    ActiveSupport::NumberHelper.number_to_rounded(amount, precision: 2) unless amount.nil?
  end
end
