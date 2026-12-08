# latest_stock_price

Gem-style client for the RapidAPI "Latest Stock Price" API. Standard library only.

```ruby
LatestStockPrice.configure do |config|
  config.api_key = ENV["RAPIDAPI_KEY"]
  # Paths are overridable if the RapidAPI listing renames them:
  # config.price_path = "/price"
end

LatestStockPrice.price("AAPL")             # => Hash or nil
LatestStockPrice.prices(["AAPL", "MSFT"])  # => Array<Hash>
LatestStockPrice.price_all                 # => Array<Hash>
```

Errors all inherit from `LatestStockPrice::Error`: `ConfigurationError`,
`ConnectionError`, `UnauthorizedError`, `RateLimitedError`, `ResponseError`, `ParseError`.
