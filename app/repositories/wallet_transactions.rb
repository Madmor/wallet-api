# frozen_string_literal: true

class WalletTransactions < ApplicationRepository
  TYPES = {
    "credit" => "Transactions::Credit",
    "debit" => "Transactions::Debit",
    "transfer" => "Transactions::Transfer",
  }.freeze

  def default_scope
    WalletTransaction.all
  end

  private def sort_order
    { created_at: :desc, id: :desc }
  end

  private def filter_by_wallet_id(wallet_id)
    @scope.involving(wallet_id)
  end

  private def filter_by_type(type)
    @scope.where(type: TYPES.fetch(type))
  end

  private def filter_by_direction(direction)
    wallet_id = @options.fetch(:wallet_id)
    case direction
    when "incoming" then @scope.where(target_wallet_id: wallet_id)
    when "outgoing" then @scope.where(source_wallet_id: wallet_id)
    end
  end
end
