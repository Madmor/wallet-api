# frozen_string_literal: true

module EndUser
  class ApiController < ApplicationController
    include Authentication

    private def query_params
      request.query_parameters
    end

    private def request_body
      request.request_parameters
    end
  end
end
