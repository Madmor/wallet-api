# frozen_string_literal: true

# Base for business logic. Services raise the typed errors below and
# ExceptionOutput maps each one to an HTTP status; change one -> change the other.
class AppService
  class Error < ::StandardError
  end

  class NotFound < Error
  end

  class Unauthenticated < Error
  end

  class Unauthorized < Error
  end

  class Invalid < Error
  end

  class BadRequest < Error
  end

  class InsufficientFunds < Invalid
  end

  class TooManyRequests < Error
  end

  class UpstreamUnavailable < Error
  end

  def exist!(object, on_error: "Not found")
    raise NotFound, on_error if object.nil?

    object
  end

  def authenticate!(object, on_error: "Invalid email or password")
    raise Unauthenticated, on_error unless object

    object
  end

  def authorize!(*permissions, on_error: "You are not allowed to perform this action")
    raise Unauthorized, on_error if permissions.none?
  end

  def validate!(input)
    return unless input
    raise ActiveRecord::RecordInvalid, input unless input.valid?

    input
  end

  def assert!(*truths, on_error: "Invalid request", error_class: Invalid)
    raise error_class, on_error if truths.none?
  end

  # Joins an outer transaction when one is open, so services compose.
  def transaction(**options, &block)
    ActiveRecord::Base.transaction(**options, &block)
  end

  def integer(id)
    return unless id.is_a?(Integer) || id.is_a?(String)
    return if id.to_i.negative?
    return id if id.is_a?(Integer)

    Integer(id, 10, exception: false)
  end
end
