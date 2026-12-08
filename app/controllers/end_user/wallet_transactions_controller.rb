# frozen_string_literal: true

module EndUser
  class WalletTransactionsController < ApiController
    def index
      input = validate! V1::TransactionFilterInput.new(query_params)
      wallet, transactions, pagination = service.all(params[:wallet_id], input.output)
      render_json_array transactions, wallet: wallet, pagination: pagination
    end

    def deposit
      input = validate! V1::DepositInput.new(request_body)
      transaction = service.deposit(params[:wallet_id], input.output)
      render_json transaction, status: :created
    end

    def withdraw
      input = validate! V1::WithdrawalInput.new(request_body)
      transaction = service.withdraw(params[:wallet_id], input.output)
      render_json transaction, status: :created
    end

    def transfer
      input = validate! V1::TransferInput.new(request_body)
      transaction = service.transfer(params[:wallet_id], input.output)
      render_json transaction, status: :created
    end

    private def default_output
      V1::WalletTransactionOutput
    end

    private def service
      @service ||= WalletTransactionService.new(current_user)
    end
  end
end
