# frozen_string_literal: true

module Accounts
  # Caps failed sign-ins per email and per IP address within a sliding WINDOW; past a
  # limit, sign-in answers 429 until the oldest failure ages out. Unknown emails are
  # counted like known ones, so a 429 never reveals whether an address exists. Counts
  # live in the database because Rails.cache is a null store outside production.
  class LoginThrottle
    WINDOW = 15.minutes
    LIMITS = { email: 5, ip: 20 }.freeze
    MESSAGE = "Too many sign-in attempts, try again later"

    def initialize(email:, ip_address:)
      @keys = {
        email: email.to_s.strip.downcase.presence&.then { |address| "email:#{address}" },
        ip: ip_address.presence&.then { |address| "ip:#{address}" },
      }.compact
    end

    # @raise [AppService::TooManyRequests] when any key is at its limit
    def check!
      blocked = @keys.any? { |scope, key| recent(key).count >= LIMITS.fetch(scope) }
      raise AppService::TooManyRequests, MESSAGE if blocked
    end

    def record_failure!
      @keys.each_value { |key| SignInFailure.create!(throttle_key: key) }
      SignInFailure.where(throttle_key: @keys.values)
                   .where("created_at <= ?", WINDOW.ago).delete_all
    end

    # Only the email's count: an IP that guessed many addresses stays throttled.
    def reset!
      SignInFailure.where(throttle_key: @keys[:email]).delete_all if @keys[:email]
    end

    private def recent(key)
      SignInFailure.where(throttle_key: key).where(created_at: WINDOW.ago..)
    end
  end
end
