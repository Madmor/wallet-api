# frozen_string_literal: true

module V1
  class DepositInput < ::ApplicationInput
    required(:amount).decimal
    optional(:description).string max_length: 255
  end
end
