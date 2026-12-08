# frozen_string_literal: true

require "rails_helper"

RSpec.describe WalletTransaction do
  let(:user) { create_user }
  let(:other) { create_user(name: "Bob") }

  describe "STI validations" do
    it "accepts a credit with only a target wallet" do
      credit = Transactions::Credit.new(target_wallet: user.wallet, amount: "10.00")

      expect(credit).to be_valid
    end

    it "rejects a credit that names a source wallet" do
      credit = Transactions::Credit.new(
        source_wallet: other.wallet, target_wallet: user.wallet, amount: 10,
      )

      expect(credit).not_to be_valid
      expect(credit.errors.full_messages).to eq(["Source wallet must be blank"])
    end

    it "rejects a debit that names a target wallet" do
      debit = Transactions::Debit.new(
        source_wallet: user.wallet, target_wallet: other.wallet, amount: 10,
      )

      expect(debit).not_to be_valid
      expect(debit.errors.full_messages).to eq(["Target wallet must be blank"])
    end

    it "rejects a debit without a source wallet" do
      debit = Transactions::Debit.new(amount: 10)

      expect(debit).not_to be_valid
      expect(debit.errors.full_messages).to eq(["Source wallet can't be blank"])
    end

    it "rejects a transfer to the same wallet" do
      transfer = Transactions::Transfer.new(
        source_wallet: user.wallet, target_wallet: user.wallet, amount: 10,
      )

      expect(transfer).not_to be_valid
      expect(transfer.errors.full_messages)
        .to eq(["Target wallet must differ from the source wallet"])
    end

    it "rejects zero, negative and sub-cent amounts" do
      ["0", "-5", "1.005"].each do |amount|
        credit = Transactions::Credit.new(target_wallet: user.wallet, amount: amount)

        expect(credit).not_to be_valid, "expected #{amount} to be invalid"
      end
    end
  end

  describe "database check constraints" do
    it "refuses a credit row with a source wallet even when validations are skipped" do
      row = Transactions::Credit.new(
        source_wallet: other.wallet, target_wallet: user.wallet, amount: 10,
      )

      expect do
        row.save!(validate: false)
      end.to raise_error(ActiveRecord::StatementInvalid, /wallets_match_type/)
    end

    it "refuses a non-positive amount even when validations are skipped" do
      row = Transactions::Credit.new(target_wallet: user.wallet, amount: 0)

      expect do
        row.save!(validate: false)
      end.to raise_error(ActiveRecord::StatementInvalid, /amount_positive/)
    end
  end

  describe "immutability" do
    it "cannot be updated once written" do
      credit = fund(user.wallet, 10)

      expect { credit.update!(amount: 1_000) }.to raise_error(ActiveRecord::ReadOnlyRecord)
    end
  end

  describe ".balance_of" do
    it "sums credits and incoming transfers minus debits and outgoing transfers" do
      fund(user.wallet, "100.50")
      Transactions::Debit.create!(source_wallet: user.wallet, amount: "20.25")
      Transactions::Transfer.create!(source_wallet: user.wallet, target_wallet: other.wallet,
                                     amount: 30)
      fund(other.wallet, 5)
      Transactions::Transfer.create!(source_wallet: other.wallet, target_wallet: user.wallet,
                                     amount: "1.10")

      expect(described_class.balance_of(user.wallet.id)).to eq(BigDecimal("51.35"))
      expect(other.wallet.balance).to eq(BigDecimal("33.90"))
    end

    it "is zero for a wallet with no rows" do
      expect(user.wallet.balance).to eq(BigDecimal("0"))
    end
  end
end
