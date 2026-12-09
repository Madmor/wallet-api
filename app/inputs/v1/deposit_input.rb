# frozen_string_literal: true

module V1
  class DepositInput < ::ApplicationInput
    required(:amount).decimal
    optional(:description).string max_length: 255
    # Filled from the Idempotency-Key header by the controller, never from the body.
    optional(:idempotency_key).string max_length: 255
  end
end
