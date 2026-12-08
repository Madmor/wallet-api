# frozen_string_literal: true

class Wallets < ApplicationRepository
  def default_scope
    Wallet.includes(:owner)
  end

  private def sort_order
    { id: :asc }
  end

  # Wallets the user controls: their own plus those of their teams.
  private def filter_by_controlled_by(user)
    team_ids = user.team_memberships.select(:team_id)
    @scope.where(owner: user)
          .or(@scope.where(owner_type: "Team", owner_id: team_ids))
  end
end
