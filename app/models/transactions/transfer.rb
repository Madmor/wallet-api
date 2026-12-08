# frozen_string_literal: true

module Transactions
  class Transfer < WalletTransaction
    validates :source_wallet, presence: true
    validates :target_wallet, presence: true
    validate :wallets_differ

    private def wallets_differ
      return if source_wallet_id.blank? || source_wallet_id != target_wallet_id

      errors.add(:target_wallet, "must differ from the source wallet")
    end
  end
end
