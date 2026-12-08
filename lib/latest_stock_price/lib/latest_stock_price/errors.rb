# frozen_string_literal: true

module LatestStockPrice
  class Error < StandardError
  end

  class ConfigurationError < Error
  end

  class ConnectionError < Error
  end

  class ResponseError < Error
    attr_reader :status, :body

    def initialize(status, body)
      @status = status
      @body = body
      super("Latest Stock Price API responded with HTTP #{status}")
    end
  end

  class UnauthorizedError < ResponseError
  end

  class RateLimitedError < ResponseError
  end

  class ParseError < Error
  end
end
