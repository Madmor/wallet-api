# frozen_string_literal: true

module V1
  # `options[:wallet]` is the wallet the list is viewed from; it adds the
  # signed effect of each row on that wallet.
  class WalletTransactionOutput < ApiOutput
    def format
      {
        id: @object.id,
        type: @object.type.demodulize.underscore,
        amount: money(@object.amount),
        **signed_amount,
        **wallets,
        description: @object.description,
        performed_by_id: @object.performed_by_id,
        created_at: @object.created_at.iso8601,
      }
    end

    private def wallets
      { source_wallet_id: @object.source_wallet_id, target_wallet_id: @object.target_wallet_id }
    end

    private def signed_amount
      wallet = @options[:wallet]
      return {} unless wallet

      { signed_amount: money(@object.amount_for(wallet)) }
    end
  end
end
