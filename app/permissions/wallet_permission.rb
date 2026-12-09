# frozen_string_literal: true

# Who may act on a wallet.
#   - admins: every wallet
#   - a user: their own wallet and their teams' wallets
#   - stock wallets: admins only
# A Credit brings money in from outside the system, so only an admin may make one,
# on any wallet. Any existing wallet may RECEIVE a transfer; only the source is checked.
class WalletPermission
  def initialize(user, wallet)
    @user = user
    @wallet = wallet
  end

  def see?
    control?
  end

  def deposit?
    @wallet.present? && @user&.admin? == true
  end

  def withdraw?
    control?
  end

  def transfer_from?
    control?
  end

  private def control?
    return false unless @user && @wallet
    return true if @user.admin?

    case @wallet.owner_type
    when "User" then @wallet.owner_id == @user.id
    when "Team" then @user.team_memberships.exists?(team_id: @wallet.owner_id)
    else false
    end
  end
end
