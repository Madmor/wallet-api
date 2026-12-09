# frozen_string_literal: true

require "rails_helper"

RSpec.describe WalletTransactions do
  let(:alice) { create_user(name: "Alice") }
  let(:bob) { create_user(name: "Bob") }

  def page(**options)
    described_class.new.filter(options.merge(wallet_id: alice.wallet.id)).paginate
  end

  it "filters the wallet's rows by direction" do
    credit = fund(alice.wallet, 10)
    outgoing = Transactions::Transfer.create!(source_wallet: alice.wallet,
                                              target_wallet: bob.wallet, amount: 1)
    incoming = Transactions::Transfer.create!(source_wallet: bob.wallet,
                                              target_wallet: alice.wallet, amount: 1)
    fund(bob.wallet, 5)

    expect(page(direction: "incoming").first).to eq([incoming, credit])
    expect(page(direction: "outgoing").first).to eq([outgoing])
  end

  it "clamps the limit between 1 and MAX_LIMIT" do
    expect(page(limit: 1_000).last[:limit]).to eq(described_class::MAX_LIMIT)
    expect(page(limit: 0).last[:limit]).to eq(1)
  end

  it "clamps an offset too large for the database instead of failing" do
    rows, pagination = page(offset: 99_999_999_999_999_999_999_999)

    expect(rows).to eq([])
    expect(pagination[:offset]).to eq(described_class::MAX_OFFSET)
  end
end
