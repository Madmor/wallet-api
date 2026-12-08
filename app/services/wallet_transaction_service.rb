# frozen_string_literal: true

# Every money movement is one ledger row written inside a DB transaction.
# Anything that takes money OUT of a wallet first locks that wallet's row
# (SELECT ... FOR UPDATE), so concurrent debits serialize and the balance
# check cannot be raced into an overdraft. Credits only add, so they need no
# lock. Only one wallet is ever locked per movement, so there is no deadlock.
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

  def deposit(wallet_id, params)
    wallet = @wallets.find!(wallet_id)
    authorize! @wallets.permission(wallet).deposit?

    transaction do
      Transactions::Credit.create!(target_wallet: wallet, **movement(params))
    end
  end

  def withdraw(wallet_id, params)
    wallet = @wallets.find!(wallet_id)
    authorize! @wallets.permission(wallet).withdraw?

    debit(wallet, params[:amount]) do
      Transactions::Debit.create!(source_wallet: wallet, **movement(params))
    end
  end

  def transfer(wallet_id, params)
    source = @wallets.find!(wallet_id)
    authorize! @wallets.permission(source).transfer_from?
    target = transfer_target!(source, params[:target_wallet_id])

    debit(source, params[:amount]) do
      Transactions::Transfer.create!(
        source_wallet: source, target_wallet: target, **movement(params),
      )
    end
  end

  private def movement(params)
    { amount: params[:amount], description: params[:description], performed_by: @user }
  end

  private def transfer_target!(source, target_wallet_id)
    target = exist! Wallet.find_by(id: target_wallet_id), on_error: "Target wallet not found"
    assert! source.id != target.id, on_error: "Cannot transfer to the same wallet"
    target
  end

  private def debit(wallet, amount)
    transaction do
      wallet.lock!
      assert! amount.present? && wallet.balance >= amount,
              on_error: "Insufficient funds",
              error_class: InsufficientFunds
      yield
    end
  end
end
