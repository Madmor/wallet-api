# frozen_string_literal: true

require_relative "lib/latest_stock_price/version"

Gem::Specification.new do |spec|
  spec.name = "latest_stock_price"
  spec.version = LatestStockPrice::VERSION
  spec.authors = ["Wallet API"]
  spec.summary = "Client for the RapidAPI Latest Stock Price API"
  spec.description = "Wraps the price, prices and price_all endpoints with Net::HTTP only."
  spec.license = "MIT"
  spec.required_ruby_version = ">= 2.6"

  spec.files = Dir["lib/**/*.rb"]
  spec.require_paths = ["lib"]
  spec.metadata["rubygems_mfa_required"] = "true"
end
