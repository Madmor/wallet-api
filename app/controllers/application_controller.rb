# frozen_string_literal: true

class ApplicationController < ActionController::API
  include RenderJson

  rescue_from StandardError do |exception|
    log_error(exception)
    render_json exception, ExceptionOutput
  end

  private def log_error(exception)
    return unless ExceptionOutput.new(exception).status >= 500

    Rails.logger.error("#{exception.class}: #{exception.message}")
    Rails.logger.error(Array(exception.backtrace).first(10).join("\n"))
  end
end
