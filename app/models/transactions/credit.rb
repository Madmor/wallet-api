# frozen_string_literal: true

module Transactions
  class Credit < WalletTransaction
    validates :source_wallet, absence: true
    validates :target_wallet, presence: true
  end
end
