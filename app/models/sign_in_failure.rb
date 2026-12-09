# frozen_string_literal: true

# One failed sign-in, counted against a throttle key ("email:<address>" or "ip:<address>").
class SignInFailure < ApplicationRecord
end
