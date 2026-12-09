# frozen_string_literal: true

require "rails_helper"
require "open3"

# The gem must work outside Rails: it declares no runtime dependency, so nothing from
# ActiveSupport (delegate, presence, ...) may creep into lib/latest_stock_price.
RSpec.describe LatestStockPrice do
  let(:lib_path) { Rails.root.join("lib/latest_stock_price/lib").to_s }
  let(:script) do
    <<~RUBY
      require "latest_stock_price"
      begin
        LatestStockPrice.price("AAPL")
      rescue LatestStockPrice::ConfigurationError => e
        puts "price: \#{e.class}"
      end
      puts "active_support: \#{defined?(ActiveSupport).inspect}"
    RUBY
  end

  it "requires and dispatches in a plain ruby process, without Rails" do
    output, status = Bundler.with_unbundled_env do
      Open3.capture2e({ "RAPIDAPI_KEY" => nil }, RbConfig.ruby, "-I", lib_path, "-e", script)
    end

    expect(status).to be_success
    expect(output).to eq("price: LatestStockPrice::ConfigurationError\nactive_support: nil\n")
  end
end
