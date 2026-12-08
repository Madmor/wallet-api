# frozen_string_literal: true

# Bearer-token sign-in check. The token is the one returned by POST /sessions.
module Authentication
  extend ActiveSupport::Concern

  BEARER_PATTERN = /\ABearer\s+(.+)\z/.freeze

  included do
    before_action :authenticate_request!
  end

  private def authenticate_request!
    @current_session = Session.authenticate(bearer_token)
    raise AppService::Unauthenticated, "Missing or invalid access token" unless @current_session

    @current_session.update!(last_used_at: Time.current)
  end

  private def bearer_token
    request.authorization.to_s[BEARER_PATTERN, 1]&.strip
  end

  private def current_session
    @current_session
  end

  private def current_user
    current_session&.user
  end
end
