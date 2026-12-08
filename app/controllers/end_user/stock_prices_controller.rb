# frozen_string_literal: true

module EndUser
  class StockPricesController < ApiController
    def price
      input = validate! V1::StockPriceInput.new(query_params)
      render_json service.price(input.output[:symbol])
    end

    def prices
      input = validate! V1::StockPricesInput.new(query_params)
      render_json_array service.prices(input.output[:symbols])
    end

    def price_all
      render_json_array service.price_all
    end

    private def default_output
      V1::StockPriceOutput
    end

    private def service
      @service ||= StockPriceService.new(current_user)
    end
  end
end
