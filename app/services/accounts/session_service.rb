# frozen_string_literal: true

module Accounts
  class SessionService < AppService
    # Verified against when the email is unknown, so a miss costs the same
    # PBKDF2 work as a wrong password and response time does not reveal which.
    DUMMY_DIGEST = PasswordDigest.create(SecureRandom.hex(16))

    def sign_in(params, ip_address: nil, user_agent: nil)
      throttle = LoginThrottle.new(email: params[:email], ip_address: ip_address)
      throttle.check!

      user = User.lookup_by_email(params[:email])
      authenticated = authenticate_password(user, params[:password])
      throttle.record_failure! unless authenticated
      authenticate!(authenticated)
      throttle.reset!

      Session.start!(user, ip_address: ip_address, user_agent: user_agent)
    end

    def sign_out(session)
      exist!(session).revoke!
      session
    end

    private def authenticate_password(user, password)
      return user.authenticate(password) if user

      PasswordDigest.verify(DUMMY_DIGEST, password)
      false
    end
  end
end
