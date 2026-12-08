# frozen_string_literal: true

module V1
  class SessionCreationInput < ::ApplicationInput
    required(:email).string max_length: 255
    required(:password).string max_length: 1024
  end
end
