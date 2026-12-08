# frozen_string_literal: true

# Any model that includes this owns exactly one wallet, created with it.
module Walletable
  extend ActiveSupport::Concern

  included do
    has_one :wallet, as: :owner, dependent: :restrict_with_exception, inverse_of: :owner

    after_create :create_wallet!
  end

  delegate :balance, to: :wallet
end
