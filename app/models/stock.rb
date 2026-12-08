# frozen_string_literal: true

class Stock < ApplicationRecord
  include Walletable

  validates :name, presence: true
  validates :symbol, presence: true, uniqueness: { case_sensitive: false }

  before_validation { self.symbol = symbol.to_s.strip.upcase.presence }
end
