# frozen_string_literal: true

class StockPriceService < AppService
  def initialize(user, client: LatestStockPrice.client)
    super()
    @user = user
    @client = client
  end

  def price(symbol)
    quote = upstream { @client.price(symbol) }
    exist! quote, on_error: "No price found for #{symbol}"
  end

  def prices(symbols)
    upstream { @client.prices(symbols) }
  end

  def price_all
    upstream { @client.price_all }
  end

  private def upstream
    yield
  rescue LatestStockPrice::ConfigurationError => e
    Rails.logger.error("[LatestStockPrice] #{e.message}")
    raise UpstreamUnavailable, "Stock price service is not configured"
  rescue LatestStockPrice::Error => e
    Rails.logger.warn("[LatestStockPrice] #{e.class}: #{e.message}")
    raise UpstreamUnavailable, "Stock price service is unavailable"
  end
end
