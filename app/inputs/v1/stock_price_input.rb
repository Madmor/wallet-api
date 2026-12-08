# frozen_string_literal: true

module V1
  class StockPriceInput < ::ApplicationInput
    required(:symbol).string max_length: 32
  end
end
