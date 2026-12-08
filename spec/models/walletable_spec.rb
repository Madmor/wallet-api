# frozen_string_literal: true

require "rails_helper"

RSpec.describe Walletable do
  it "gives every user, team and stock exactly one wallet" do
    owners = [create_user, create_team, create_stock]

    expect(owners.map { |owner| [owner.wallet.owner_type, owner.wallet.owner_id] })
      .to eq(owners.map { |owner| [owner.class.name, owner.id] })
    expect(Wallet.count).to eq(3)
  end

  it "exposes the summed balance on the owner" do
    team = create_team
    fund(team.wallet, "12.34")

    expect(team.balance).to eq(BigDecimal("12.34"))
  end
end
