# frozen_string_literal: true

class ArrayOutput < ApiOutput
  def initialize(object, options = {})
    super
    @object = Array(@object)
  end

  def root_json
    json = { "data" => format.as_json }
    json["pagination"] = @options[:pagination].as_json if @options[:pagination]
    json
  end

  def format
    item_output = @options.fetch(:item_output)
    item_options = @options.except(:item_output, :pagination, :status)
    @object.map { |item| item_output.new(item, item_options.dup).as_json }
  end
end
