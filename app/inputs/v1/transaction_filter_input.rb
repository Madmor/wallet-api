# frozen_string_literal: true

module V1
  class TransactionFilterInput < ::ApplicationInput
    optional(:type).string in: ["credit", "debit", "transfer"]
    optional(:direction).string in: ["incoming", "outgoing"]
    optional(:limit).integer
    optional(:offset).integer
  end
end
