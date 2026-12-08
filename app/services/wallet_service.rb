# frozen_string_literal: true

class WalletService < AppService
  def initialize(user)
    super()
    @user = user
  end

  def all
    Wallets.new.filter(controlled_by: @user).to_a
  end

  def see(id)
    wallet = find!(id)
    authorize! permission(wallet).see?
    wallet
  end

  def find!(id)
    exist! Wallet.includes(:owner).find_by(id: integer(id)), on_error: "Wallet not found"
  end

  def permission(wallet)
    WalletPermission.new(@user, wallet)
  end
end
