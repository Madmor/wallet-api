# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

require "latest_stock_price/version"
require "latest_stock_price/errors"
require "latest_stock_price/configuration"
require "latest_stock_price/client"

module LatestStockPrice
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield configuration
    end

    def reset_configuration!
      @configuration = Configuration.new
    end

    def client
      Client.new(configuration)
    end

    def price(symbol)
      client.price(symbol)
    end

    def prices(symbols)
      client.prices(symbols)
    end

    def price_all
      client.price_all
    end
  end
end
