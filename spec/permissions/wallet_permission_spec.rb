# frozen_string_literal: true

require "rails_helper"

RSpec.describe WalletPermission do
  let(:user) { create_user }
  let(:admin) { create_user(name: "Root", admin: true) }
  let(:stock) { create_stock }

  def allowed?(actor, wallet)
    described_class.new(actor, wallet).withdraw?
  end

  it "lets a user control only their own and their teams' wallets" do
    own_team = create_team(members: [user])
    other_team = create_team(name: "Other")

    expect(
      [user.wallet, own_team.wallet, other_team.wallet, stock.wallet, admin.wallet].map do |w|
        allowed?(user, w)
      end,
    ).to eq([true, true, false, false, false])
  end

  it "lets only an admin credit a wallet, including their own" do
    team = create_team(members: [user])
    wallets = [user.wallet, team.wallet, stock.wallet, admin.wallet]

    expect(wallets.map { |wallet| described_class.new(user, wallet).deposit? })
      .to eq([false, false, false, false])
    expect(wallets.map { |wallet| described_class.new(admin, wallet).deposit? })
      .to eq([true, true, true, true])
  end

  it "lets an admin control every wallet" do
    expect([user.wallet, stock.wallet].map { |wallet| allowed?(admin, wallet) }).to eq([true, true])
  end
end
