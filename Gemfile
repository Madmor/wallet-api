# frozen_string_literal: true

source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby "2.6.8"

gem "pg", "~> 1.1"
gem "puma", "~> 5.0"
gem "rails", "~> 6.1.7", ">= 6.1.7.10"

# In-repo, gem-style library under lib/latest_stock_price.
gem "latest_stock_price", path: "lib/latest_stock_price"

group :development, :test do
  gem "rspec-rails", "~> 5.1"
  gem "rubocop", "~> 1.50.2", require: false
  gem "rubocop-rails", "~> 2.19.1", require: false
  gem "rubocop-rspec", "~> 2.20.0", require: false
end

group :development do
  gem "listen", "~> 3.3"
end

gem "tzinfo-data", platforms: [:mingw, :mswin, :x64_mingw, :jruby]
