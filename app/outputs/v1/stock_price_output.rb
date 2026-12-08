# frozen_string_literal: true

module V1
  # The upstream quote shape is owned by RapidAPI, so it is passed through as-is.
  class StockPriceOutput < ApiOutput
    def format
      @object.to_h
    end
  end
end
