# frozen_string_literal: true

require "rails_helper"

RSpec.describe LatestStockPrice::Client do
  subject(:client) { described_class.new(configuration) }

  let(:configuration) do
    LatestStockPrice::Configuration.new.tap { |config| config.api_key = "test-key" }
  end
  let(:http) { instance_double(Net::HTTP) }
  let(:requests) { [] }

  def stub_response(code:, body:)
    response = instance_double(Net::HTTPResponse, code: code.to_s, body: body)
    allow(Net::HTTP).to receive(:start).and_yield(http)
    allow(http).to receive(:request) do |request|
      requests << request
      response
    end
  end

  it "fetches one symbol with the RapidAPI headers" do
    stub_response(code: 200, body: '[{"symbol":"AAPL","lastPrice":190.1}]')

    expect(client.price(" AAPL ")).to eq("symbol" => "AAPL", "lastPrice" => 190.1)
    expect(requests.first.path).to eq("/equities-enhanced?Symbols=AAPL")
    expect(requests.first["X-RapidAPI-Key"]).to eq("test-key")
    expect(requests.first["X-RapidAPI-Host"]).to eq("latest-stock-price.p.rapidapi.com")
  end

  it "fetches several symbols in one request" do
    stub_response(code: 200, body: "[]")

    client.prices("AAPL, MSFT,AAPL")

    expect(requests.first.path).to eq("/equities-enhanced?Symbols=AAPL%2CMSFT")
  end

  it "fetches every price from the configured path" do
    configuration.price_all_path = "/any"
    stub_response(code: 200, body: '[{"symbol":"X"}]')

    expect(client.price_all).to eq([{ "symbol" => "X" }])
    expect(requests.first.path).to eq("/any")
  end

  it "raises typed errors for HTTP failures" do
    stub_response(code: 401, body: "denied")
    expect { client.price_all }.to raise_error(LatestStockPrice::UnauthorizedError)

    stub_response(code: 429, body: "slow down")
    expect { client.price_all }.to raise_error(LatestStockPrice::RateLimitedError)

    stub_response(code: 503, body: "down")
    expect { client.price_all }.to raise_error(LatestStockPrice::ResponseError, /HTTP 503/)
  end

  it "raises ParseError on a non-JSON body" do
    stub_response(code: 200, body: "<html>")

    expect { client.price_all }.to raise_error(LatestStockPrice::ParseError)
  end

  it "raises ParseError when the body is a JSON object instead of a list" do
    stub_response(code: 200, body: '{"message":"You have exceeded the rate limit"}')

    expect { client.price("AAPL") }
      .to raise_error(LatestStockPrice::ParseError, "unexpected response shape: expected a list")
    expect { client.price_all }.to raise_error(LatestStockPrice::ParseError)
  end

  it "wraps network failures" do
    allow(Net::HTTP).to receive(:start).and_raise(SocketError, "no dns")

    expect { client.price_all }.to raise_error(LatestStockPrice::ConnectionError, /no dns/)
  end

  it "wraps dropped connections and malformed HTTP as network failures" do
    [EOFError, IOError, Net::HTTPBadResponse, Net::ReadTimeout, Net::ProtocolError].each do |error|
      allow(Net::HTTP).to receive(:start).and_raise(error)

      expect { client.price_all }.to raise_error(LatestStockPrice::ConnectionError)
    end
  end

  it "connects with the configured timeouts" do
    configuration.open_timeout = 2
    configuration.read_timeout = 3
    stub_response(code: 200, body: "[]")

    client.price_all

    expect(Net::HTTP).to have_received(:start)
      .with("latest-stock-price.p.rapidapi.com", 443, use_ssl: true, open_timeout: 2,
                                                      read_timeout: 3)
  end

  it "refuses to call out without an api key" do
    configuration.api_key = nil

    expect { client.price_all }.to raise_error(LatestStockPrice::ConfigurationError)
  end

  it "validates its arguments" do
    expect { client.price("") }.to raise_error(ArgumentError)
    expect { client.prices([]) }.to raise_error(ArgumentError)
  end
end
