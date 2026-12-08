# frozen_string_literal: true

module RenderJson
  extend ActiveSupport::Concern

  private def render_json(object, output = default_output, **options)
    presenter = output.new(object, options)
    render json: presenter.root_json, status: presenter.status
  end

  private def render_json_array(objects, output = default_output, **options)
    presenter = output.array(objects, **options)
    render json: presenter.root_json, status: presenter.status
  end

  private def validate!(input)
    raise ActiveRecord::RecordInvalid, input unless input.valid?

    input
  end

  private def default_output
    ApiOutput
  end
end
