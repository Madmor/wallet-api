# frozen_string_literal: true

module EndUser
  class WalletTransactionsController < ApiController
    def index
      input = validate! V1::TransactionFilterInput.new(query_params)
      wallet, transactions, pagination = service.all(params[:wallet_id], input.output)
      render_json_array transactions, wallet: wallet, pagination: pagination
    end

    def deposit
      input = validate! V1::DepositInput.new(movement_params)
      render_movement service.deposit(params[:wallet_id], input.output)
    end

    def withdraw
      input = validate! V1::WithdrawalInput.new(movement_params)
      render_movement service.withdraw(params[:wallet_id], input.output)
    end

    def transfer
      input = validate! V1::TransferInput.new(movement_params)
      render_movement service.transfer(params[:wallet_id], input.output)
    end

    # The header always wins, so a body cannot smuggle in a key of its own.
    private def movement_params
      request_body.merge("idempotency_key" => request.headers["Idempotency-Key"])
    end

    # 201 for a new row, 200 when an idempotency key replayed an earlier one.
    private def render_movement(transaction)
      render_json transaction, status: transaction.previously_new_record? ? :created : :ok
    end

    private def default_output
      V1::WalletTransactionOutput
    end

    private def service
      @service ||= WalletTransactionService.new(current_user)
    end
  end
end
