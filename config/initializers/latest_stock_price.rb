# frozen_string_literal: true

LatestStockPrice.configure do |config|
  config.api_key = ENV.fetch("RAPIDAPI_KEY", nil)
end
