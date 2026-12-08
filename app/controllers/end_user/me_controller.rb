# frozen_string_literal: true

module EndUser
  class MeController < ApiController
    def show
      render_json current_user
    end

    private def default_output
      V1::UserOutput
    end
  end
end
