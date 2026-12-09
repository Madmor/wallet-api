# frozen_string_literal: true

module LatestStockPrice
  class Client
    def initialize(configuration = LatestStockPrice.configuration)
      @configuration = configuration
    end

    # @param symbol [String] a single ticker, e.g. "AAPL"
    # @return [Hash, nil] the quote for that ticker, nil when the API has none
    def price(symbol)
      symbol = symbol.to_s.strip
      raise ArgumentError, "symbol is required" if symbol.empty?

      get(@configuration.price_path, @configuration.symbols_param => symbol).first
    end

    # @param symbols [Array<String>, String] tickers, as an array or comma-separated
    # @return [Array<Hash>]
    def prices(symbols)
      symbols = normalize_symbols(symbols)
      raise ArgumentError, "at least one symbol is required" if symbols.empty?

      get(@configuration.prices_path, @configuration.symbols_param => symbols.join(","))
    end

    # @return [Array<Hash>]
    def price_all
      get(@configuration.price_all_path)
    end

    private def normalize_symbols(symbols)
      list = symbols.is_a?(String) ? symbols.split(",") : Array(symbols)
      list.map { |symbol| symbol.to_s.strip }.reject(&:empty?).uniq
    end

    private def get(path, query = {})
      @configuration.validate!
      uri = build_uri(path, query)
      request = Net::HTTP::Get.new(uri)
      request["X-RapidAPI-Key"] = @configuration.api_key
      request["X-RapidAPI-Host"] = @configuration.host
      request["Accept"] = "application/json"

      handle(perform(uri, request))
    end

    private def build_uri(path, query)
      uri = URI::HTTPS.build(host: @configuration.host, path: path)
      uri.query = URI.encode_www_form(query) unless query.empty?
      uri
    end

    private def perform(uri, request)
      Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: true,
        open_timeout: @configuration.open_timeout,
        read_timeout: @configuration.read_timeout,
      ) { |http| http.request(request) }
    rescue Timeout::Error, IOError, SocketError, SystemCallError, OpenSSL::SSL::SSLError,
           Net::HTTPBadResponse, Net::ProtocolError => e
      raise ConnectionError, "Latest Stock Price API unreachable: #{e.message}"
    end

    private def handle(response)
      status = response.code.to_i
      body = response.body.to_s

      case status
      when 200..299 then parse(body)
      when 401, 403 then raise UnauthorizedError.new(status, body)
      when 429 then raise RateLimitedError.new(status, body)
      else raise ResponseError.new(status, body)
      end
    end

    # Every endpoint answers with a list of quotes. An object is an error envelope
    # (quota, bad key) that slipped through with a 2xx status.
    private def parse(body)
      return [] if body.strip.empty?

      result = JSON.parse(body)
      raise ParseError, "unexpected response shape: expected a list" unless result.is_a?(Array)

      result
    rescue JSON::ParserError => e
      raise ParseError, "invalid JSON from Latest Stock Price API: #{e.message}"
    end
  end
end
