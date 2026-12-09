# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Stock prices" do
  let(:headers) { auth_headers(create_user) }
  let(:client) { instance_double(LatestStockPrice::Client) }

  before { allow(LatestStockPrice).to receive(:client).and_return(client) }

  it "returns one quote" do
    allow(client).to receive(:price).with("AAPL").and_return("symbol" => "AAPL",
                                                             "lastPrice" => 190.1)

    get "/stock_prices/price", params: { symbol: "AAPL" }, headers: headers

    expect(response.parsed_body).to eq("data" => { "symbol" => "AAPL", "lastPrice" => 190.1 })
  end

  it "returns 404 when the API has no quote" do
    allow(client).to receive(:price).with("NOPE").and_return(nil)

    get "/stock_prices/price", params: { symbol: "NOPE" }, headers: headers

    expect(response).to have_http_status(:not_found)
  end

  it "returns several quotes" do
    allow(client).to receive(:prices).with(["AAPL",
                                            "MSFT"]).and_return([{ "symbol" => "AAPL" },
                                                                 { "symbol" => "MSFT" }])

    get "/stock_prices/prices", params: { symbols: "AAPL,MSFT" }, headers: headers

    expect(response.parsed_body["data"]).to eq([{ "symbol" => "AAPL" }, { "symbol" => "MSFT" }])
  end

  it "returns every quote" do
    allow(client).to receive(:price_all).and_return([{ "symbol" => "AAPL" }])

    get "/stock_prices/price_all", headers: headers

    expect(response.parsed_body["data"]).to eq([{ "symbol" => "AAPL" }])
  end

  it "maps an upstream failure to 502 without leaking details" do
    allow(client).to receive(:price_all).and_raise(LatestStockPrice::ResponseError.new(500,
                                                                                       "secret"))

    get "/stock_prices/price_all", headers: headers

    expect(response).to have_http_status(:bad_gateway)
    expect(response.parsed_body["error"]["message"]).to eq("Stock price service is unavailable")
  end

  it "returns 422 for a symbol that is only whitespace, without calling upstream" do
    allow(client).to receive(:price)

    get "/stock_prices/price", params: { symbol: "   " }, headers: headers

    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body["error"]["message"]).to eq("Symbol can't be blank")
    expect(client).not_to have_received(:price)
  end

  it "requires sign in" do
    get "/stock_prices/price_all"

    expect(response).to have_http_status(:unauthorized)
  end
end
