# frozen_string_literal: true

module LatestStockPrice
  # Endpoint paths are configurable because the RapidAPI listing has renamed
  # them over time; the defaults target the current equities endpoints.
  class Configuration
    DEFAULT_HOST = "latest-stock-price.p.rapidapi.com"

    attr_accessor :api_key,
                  :host,
                  :open_timeout,
                  :read_timeout,
                  :price_path,
                  :prices_path,
                  :price_all_path,
                  :symbols_param

    def initialize
      @api_key = ENV.fetch("RAPIDAPI_KEY", nil)
      @host = ENV.fetch("RAPIDAPI_LATEST_STOCK_PRICE_HOST", DEFAULT_HOST)
      @open_timeout = 5
      @read_timeout = 10
      @price_path = "/equities-enhanced"
      @prices_path = "/equities-enhanced"
      @price_all_path = "/equities"
      @symbols_param = "Symbols"
    end

    def validate!
      return self unless api_key.to_s.strip.empty?

      raise ConfigurationError, "LatestStockPrice api_key is not configured"
    end
  end
end
