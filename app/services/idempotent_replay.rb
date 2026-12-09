# frozen_string_literal: true

# A movement sent again with the same Idempotency-Key returns the row the first
# request wrote instead of writing a second one. A key is unique per performing user
# (index_wallet_transactions_on_performer_and_idempotency_key) and never expires.
class IdempotentReplay
  MISMATCH = "Idempotency-Key was already used for a different request"
  # What makes two requests "the same"; keep in step with #requested.
  COMPARED = ["type", "source_wallet_id", "target_wallet_id", "amount", "description"].freeze

  # @param type [Class] the WalletTransaction subclass about to be written
  # @param attributes [Hash] the attributes it is about to be written with
  def initialize(type, attributes)
    @type = type
    @attributes = attributes
    @key = attributes[:idempotency_key]
    @user = attributes[:performed_by]
  end

  # Must run inside the movement's DB transaction: the advisory lock holds requests
  # sharing a key until that transaction ends, so only the first one writes.
  # @return [WalletTransaction, nil] the earlier row; nil when the key is absent or new
  # @raise [AppService::Invalid] when the key was used for a different request
  def find
    return if @key.nil?

    lock!
    existing = WalletTransaction.find_by(performed_by: @user, idempotency_key: @key)
    return if existing.nil?
    raise AppService::Invalid, MISMATCH unless same_request?(existing)

    existing
  end

  private def lock!
    sql = WalletTransaction.sanitize_sql_array(
      ["SELECT pg_advisory_xact_lock(hashtextextended(?, 0))", "idempotency:#{@user.id}:#{@key}"],
    )
    WalletTransaction.connection.execute(sql)
  end

  private def same_request?(existing)
    existing.attributes.values_at(*COMPARED) == requested
  end

  private def requested
    [
      @type.name,
      @attributes[:source_wallet]&.id,
      @attributes[:target_wallet]&.id,
      @attributes[:amount],
      @attributes[:description],
    ]
  end
end
