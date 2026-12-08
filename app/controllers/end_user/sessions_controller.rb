# frozen_string_literal: true

module EndUser
  class SessionsController < ApiController
    skip_before_action :authenticate_request!, only: [:create]

    def create
      input = validate! V1::SessionCreationInput.new(request_body)
      session = service.sign_in(
        input.output,
        ip_address: request.remote_ip,
        user_agent: request.user_agent,
      )
      render_json session, status: :created
    end

    def destroy
      service.sign_out(current_session)
      head :no_content
    end

    private def default_output
      V1::SessionOutput
    end

    private def service
      @service ||= Accounts::SessionService.new
    end
  end
end
