# frozen_string_literal: true

# Append-only ledger row. Subclasses (STI on `type`) fix which side is empty:
#   Credit:   source nil, target set   (deposit)
#   Debit:    source set, target nil   (withdrawal)
#   Transfer: source and target set and different
# The same rules are enforced by the `wallet_transactions_wallets_match_type`
# check constraint; change one -> change the other.
class WalletTransaction < ApplicationRecord
  AMOUNT_SCALE = 2
  MAX_AMOUNT = BigDecimal("999_999_999_999_999_999.99")

  belongs_to :source_wallet, class_name: "Wallet", optional: true
  belongs_to :target_wallet, class_name: "Wallet", optional: true
  belongs_to :performed_by, class_name: "User", optional: true

  validates :type, presence: true
  validates :amount, presence: true,
                     numericality: { greater_than: 0, less_than_or_equal_to: MAX_AMOUNT }
  validate :amount_has_at_most_two_decimals
  validates :idempotency_key, length: { maximum: 255 }, allow_nil: true

  scope :involving, lambda { |wallet_id|
    where(source_wallet_id: wallet_id).or(where(target_wallet_id: wallet_id))
  }

  def self.balance_of(wallet_id)
    sanitized = sanitize_sql_array([<<~SQL.squish, { wallet_id: wallet_id }])
      COALESCE(SUM(CASE WHEN target_wallet_id = :wallet_id THEN amount ELSE 0 END), 0)
      - COALESCE(SUM(CASE WHEN source_wallet_id = :wallet_id THEN amount ELSE 0 END), 0)
    SQL
    involving(wallet_id).pick(Arel.sql(sanitized)) || BigDecimal("0")
  end

  def readonly?
    persisted? || super
  end

  # Signed effect of this row on the given wallet.
  def amount_for(wallet)
    return amount if target_wallet_id == wallet.id
    return -amount if source_wallet_id == wallet.id

    BigDecimal("0")
  end

  # The decimal(20, 2) column rounds on assignment, so the raw value is what
  # shows whether the caller asked for sub-cent precision.
  private def amount_has_at_most_two_decimals
    raw = BigDecimal(amount_before_type_cast.to_s, exception: false)
    return if raw.nil? || raw.round(AMOUNT_SCALE) == raw

    errors.add(:amount, "must have at most #{AMOUNT_SCALE} decimal places")
  end
end
