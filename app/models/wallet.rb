# frozen_string_literal: true

class Wallet < ApplicationRecord
  belongs_to :owner, polymorphic: true, inverse_of: :wallet

  has_many :incoming_transactions,
           class_name: "WalletTransaction",
           foreign_key: :target_wallet_id,
           inverse_of: :target_wallet,
           dependent: :restrict_with_exception
  has_many :outgoing_transactions,
           class_name: "WalletTransaction",
           foreign_key: :source_wallet_id,
           inverse_of: :source_wallet,
           dependent: :restrict_with_exception

  validates :owner_id, uniqueness: { scope: :owner_type }

  def transactions
    WalletTransaction.involving(id)
  end

  # Balance is never stored: it is the sum of the ledger rows on each side.
  def balance
    WalletTransaction.balance_of(id)
  end
end
