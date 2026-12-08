# frozen_string_literal: true

module V1
  class StockPricesInput < ::ApplicationInput
    required(:symbols).array_of_strings
  end
end
