# frozen_string_literal: true

module V1
  class SessionOutput < ApiOutput
    def format
      {
        token: @object.token,
        token_type: "Bearer",
        expires_at: @object.expires_at.iso8601,
        user: UserOutput.new(@object.user).as_json,
      }
    end
  end
end
