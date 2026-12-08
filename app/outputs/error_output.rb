# frozen_string_literal: true

class ErrorOutput
  attr_reader :options

  def initialize(object, options = {})
    @object = object
    @options = options
    @options[:status] = Rack::Utils.status_code(@options[:status] || 422)
  end

  def root_json
    { "error" => { "code" => status, "message" => error_message }.merge(details).as_json }
  end

  def status
    @options[:status]
  end

  def error_message
    if @object.respond_to?(:errors)
      @object.errors.full_messages.first
    else
      @object.to_s
    end
  end

  def details
    return {} unless @object.respond_to?(:errors)

    { "details" => @object.errors.to_hash(true) }
  end
end
