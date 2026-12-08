# frozen_string_literal: true

module Transactions
  class Debit < WalletTransaction
    validates :source_wallet, presence: true
    validates :target_wallet, absence: true
  end
end
