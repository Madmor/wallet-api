# frozen_string_literal: true

# Maps an exception to an HTTP status and a safe message. Unknown exceptions
# render a generic 500 so internals never leak to the client.
class ExceptionOutput < ErrorOutput
  STATUS_BY_CLASS = {
    "AppService::NotFound" => 404,
    "ActiveRecord::RecordNotFound" => 404,
    "AppService::Unauthenticated" => 401,
    "AppService::Unauthorized" => 403,
    "AppService::BadRequest" => 400,
    "ActionController::ParameterMissing" => 400,
    "ActionDispatch::Http::Parameters::ParseError" => 400,
    "AppService::Invalid" => 422,
    "ActiveRecord::RecordInvalid" => 422,
    "AppService::TooManyRequests" => 429,
    "ActiveRecord::Deadlocked" => 409,
    "ActiveRecord::LockWaitTimeout" => 409,
    "AppService::UpstreamUnavailable" => 502,
  }.freeze

  # Lock errors carry the SQL that failed, so they get a fixed message instead.
  CONFLICT_MESSAGE = "The wallet is busy with another request, please retry"

  def initialize(exception, options = {})
    super(exception, options.merge(status: status_for(exception)))
  end

  def error_message
    return @object.record.errors.full_messages.first if record_invalid?
    return CONFLICT_MESSAGE if status == 409
    return @object.message if status < 500

    status == 502 ? @object.message : "Internal server error"
  end

  def details
    return {} unless record_invalid?

    { "details" => @object.record.errors.to_hash(true) }
  end

  private def record_invalid?
    @object.is_a?(ActiveRecord::RecordInvalid) && @object.record.respond_to?(:errors)
  end

  private def status_for(exception)
    match = exception.class.ancestors.map(&:name).find { |name| STATUS_BY_CLASS.key?(name) }
    STATUS_BY_CLASS.fetch(match, 500)
  end
end
