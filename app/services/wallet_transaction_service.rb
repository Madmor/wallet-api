# frozen_string_literal: true

# Every money movement is one ledger row written inside a DB transaction.
# Anything that takes money OUT of a wallet first locks that wallet's row, so
# concurrent debits on it serialize and the balance check cannot be raced into an
# overdraft. Credits only add, so they need no lock.
#
# The lock is FOR NO KEY UPDATE, not FOR UPDATE: inserting a row takes FOR KEY SHARE
# on both referenced wallets for the foreign-key check, which FOR UPDATE blocks, so
# opposite transfers A->B and B->A would deadlock. Change the lock -> re-run the
# "without deadlocking" spec.
class WalletTransactionService < AppService
  def initialize(user)
    super()
    @user = user
    @wallets = WalletService.new(user)
  end

  def all(wallet_id, params = {})
    wallet = @wallets.see(wallet_id)
    records, pagination = WalletTransactions.new.filter(params.merge(wallet_id: wallet.id)).paginate
    [wallet, records, pagination]
  end

  # @return [Transactions::Credit] new, or the earlier one for a repeated idempotency key
  #   (tell them apart with #previously_new_record?)
  def deposit(wallet_id, params)
    wallet = @wallets.find!(wallet_id)
    authorize! @wallets.permission(wallet).deposit?

    write Transactions::Credit, target_wallet: wallet, **movement(params)
  end

  def withdraw(wallet_id, params)
    wallet = @wallets.find!(wallet_id)
    authorize! @wallets.permission(wallet).withdraw?

    write Transactions::Debit, source_wallet: wallet, **movement(params)
  end

  def transfer(wallet_id, params)
    source = @wallets.find!(wallet_id)
    authorize! @wallets.permission(source).transfer_from?
    target = transfer_target!(source, params[:target_wallet_id])

    write Transactions::Transfer, source_wallet: source, target_wallet: target, **movement(params)
  end

  private def movement(params)
    {
      amount: params[:amount],
      description: params[:description],
      idempotency_key: params[:idempotency_key],
      performed_by: @user,
    }
  end

  private def transfer_target!(source, target_wallet_id)
    target = exist! Wallet.find_by(id: target_wallet_id), on_error: "Target wallet not found"
    assert! source.id != target.id, on_error: "Cannot transfer to the same wallet"
    target
  end

  # A replay is checked before the balance, so repeating a withdrawal that emptied
  # the wallet returns that withdrawal rather than "Insufficient funds".
  private def write(type, attributes)
    transaction do
      replay = IdempotentReplay.new(type, attributes).find
      next replay if replay

      source = attributes[:source_wallet]
      ensure_funds!(source, attributes[:amount]) if source
      type.create!(attributes)
    end
  end

  private def ensure_funds!(wallet, amount)
    wallet.lock!("FOR NO KEY UPDATE")
    assert! amount.present? && wallet.balance >= amount,
            on_error: "Insufficient funds",
            error_class: InsufficientFunds
  end
end
