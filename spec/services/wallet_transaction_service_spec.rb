# frozen_string_literal: true

require "rails_helper"

RSpec.describe WalletTransactionService do
  subject(:service) { described_class.new(user) }

  let(:user) { create_user }
  let(:bob) { create_user(name: "Bob") }

  describe "#deposit" do
    let(:admin) { create_user(name: "Root", admin: true) }

    it "lets an admin write one credit into any wallet" do
      admin_service = described_class.new(admin)
      credit = admin_service.deposit(user.wallet.id, amount: BigDecimal("25.50"),
                                                     description: "Top up")

      expect(credit).to be_a(Transactions::Credit)
      expect([credit.source_wallet_id, credit.target_wallet_id]).to eq([nil, user.wallet.id])
      expect(credit.performed_by).to eq(admin)
      expect(user.wallet.balance).to eq(BigDecimal("25.50"))
    end

    it "refuses a non-admin, even on their own wallet" do
      expect { service.deposit(user.wallet.id, amount: BigDecimal("1")) }
        .to raise_error(AppService::Unauthorized)
      expect(WalletTransaction.count).to eq(0)
    end

    it "raises NotFound for an unknown wallet" do
      expect { described_class.new(admin).deposit(0, amount: BigDecimal("1")) }
        .to raise_error(AppService::NotFound, "Wallet not found")
    end
  end

  describe "#withdraw" do
    before { fund(user.wallet, 100) }

    it "writes one debit out of the wallet" do
      debit = service.withdraw(user.wallet.id, amount: BigDecimal("40"))

      expect([debit.source_wallet_id, debit.target_wallet_id]).to eq([user.wallet.id, nil])
      expect(user.wallet.balance).to eq(BigDecimal("60"))
    end

    it "allows withdrawing the exact balance" do
      service.withdraw(user.wallet.id, amount: BigDecimal("100"))

      expect(user.wallet.balance).to eq(BigDecimal("0"))
    end

    it "refuses to overdraw and writes nothing" do
      expect { service.withdraw(user.wallet.id, amount: BigDecimal("100.01")) }
        .to raise_error(AppService::InsufficientFunds, "Insufficient funds")
      expect(Transactions::Debit.count).to eq(0)
    end

    it "refuses to withdraw from someone else's wallet and writes nothing" do
      fund(bob.wallet, 10)

      expect { service.withdraw(bob.wallet.id, amount: BigDecimal("1")) }
        .to raise_error(AppService::Unauthorized)
      expect([Transactions::Debit.count, bob.wallet.balance]).to eq([0, BigDecimal("10")])
    end
  end

  describe "#transfer" do
    before { fund(user.wallet, 50) }

    it "moves money between any two kinds of entity" do
      stock = create_stock

      transfer = service.transfer(user.wallet.id, target_wallet_id: stock.wallet.id,
                                                  amount: BigDecimal("20"))

      expect(transfer).to be_a(Transactions::Transfer)
      expect(user.wallet.balance).to eq(BigDecimal("30"))
      expect(stock.wallet.balance).to eq(BigDecimal("20"))
    end

    it "lets a team member move money out of the team wallet" do
      team = create_team(members: [user])
      fund(team.wallet, 10)

      service.transfer(team.wallet.id, target_wallet_id: bob.wallet.id, amount: BigDecimal("10"))

      expect([team.wallet.balance, bob.wallet.balance]).to eq([BigDecimal("0"), BigDecimal("10")])
    end

    it "refuses to move money out of someone else's wallet" do
      fund(bob.wallet, 10)

      expect do
        service.transfer(bob.wallet.id, target_wallet_id: user.wallet.id, amount: BigDecimal("1"))
      end
        .to raise_error(AppService::Unauthorized)
    end

    it "refuses a transfer to the same wallet" do
      expect do
        service.transfer(user.wallet.id, target_wallet_id: user.wallet.id, amount: BigDecimal("1"))
      end
        .to raise_error(AppService::Invalid, "Cannot transfer to the same wallet")
    end

    it "refuses an unknown target" do
      expect { service.transfer(user.wallet.id, target_wallet_id: 0, amount: BigDecimal("1")) }
        .to raise_error(AppService::NotFound, "Target wallet not found")
    end

    it "refuses to overdraw" do
      expect do
        service.transfer(user.wallet.id, target_wallet_id: bob.wallet.id,
                                         amount: BigDecimal("50.01"))
      end
        .to raise_error(AppService::InsufficientFunds)
      expect(bob.wallet.balance).to eq(BigDecimal("0"))
    end

    it "rolls the whole movement back when the write fails" do
      allow(Transactions::Transfer).to receive(:create!).and_raise(ActiveRecord::StatementInvalid,
                                                                   "boom")

      expect do
        service.transfer(user.wallet.id, target_wallet_id: bob.wallet.id, amount: BigDecimal("5"))
      end
        .to raise_error(ActiveRecord::StatementInvalid)
      expect([user.wallet.balance, bob.wallet.balance]).to eq([BigDecimal("50"), BigDecimal("0")])
    end
  end

  describe "idempotency keys" do
    before { fund(user.wallet, 50) }

    def withdraw(amount, key, by: service)
      by.withdraw(user.wallet.id, amount: BigDecimal(amount), idempotency_key: key)
    end

    it "returns the first row when the same request is sent again with the same key" do
      first = withdraw("50", "retry-1")
      again = withdraw("50", "retry-1")

      expect([again.id, again.previously_new_record?]).to eq([first.id, false])
      expect([Transactions::Debit.count, user.wallet.balance]).to eq([1, BigDecimal("0")])
    end

    it "refuses the same key with a different request and writes nothing" do
      withdraw("10", "retry-1")

      expect { withdraw("11", "retry-1") }
        .to raise_error(AppService::Invalid,
                        "Idempotency-Key was already used for a different request")
      expect(Transactions::Debit.count).to eq(1)
    end

    it "scopes a key to the user who sent it" do
      team = create_team(members: [user, bob])
      fund(team.wallet, 10)
      [user, bob].each do |member|
        described_class.new(member).withdraw(team.wallet.id, amount: BigDecimal("1"),
                                                             idempotency_key: "same")
      end

      expect(team.wallet.balance).to eq(BigDecimal("8"))
    end

    it "writes every request that comes without a key" do
      2.times { withdraw("1", nil) }

      expect(Transactions::Debit.count).to eq(2)
    end
  end

  describe "#all" do
    it "pages the wallet's rows newest first and filters by type" do
      fund(user.wallet, 10)
      service.withdraw(user.wallet.id, amount: BigDecimal("1"))
      service.transfer(user.wallet.id, target_wallet_id: bob.wallet.id, amount: BigDecimal("2"))

      _wallet, rows, pagination = service.all(user.wallet.id, limit: 2)
      _wallet, debits, = service.all(user.wallet.id, type: "debit")

      expect(rows.map(&:type)).to eq(["Transactions::Transfer", "Transactions::Debit"])
      expect(pagination).to eq(limit: 2, offset: 0, next_offset: 2, prev_offset: nil)
      expect(debits.map(&:type)).to eq(["Transactions::Debit"])
    end
  end

  describe "concurrent withdrawals" do
    self.use_transactional_tests = false

    after do
      WalletTransaction.delete_all
      TeamMembership.delete_all
      Session.delete_all
      Wallet.delete_all
      User.delete_all
    end

    it "never lets parallel debits overdraw the wallet" do
      fund(user.wallet, 100)
      threads = Array.new(4) do
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            described_class.new(user).withdraw(user.wallet.id, amount: BigDecimal("30"))
            :ok
          rescue AppService::InsufficientFunds
            :refused
          end
        end
      end

      outcomes = threads.map(&:value)

      expect([outcomes.count(:ok), outcomes.count(:refused)]).to eq([3, 1])
      expect(user.wallet.balance).to eq(BigDecimal("10"))
    end

    it "writes one row when the same key arrives on parallel requests" do
      fund(user.wallet, 100)
      threads = Array.new(3) do
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            described_class.new(user)
                           .withdraw(user.wallet.id, amount: BigDecimal("30"), idempotency_key: "k")
                           .id
          end
        end
      end

      expect(threads.map(&:value).uniq.size).to eq(1)
      expect(user.wallet.balance).to eq(BigDecimal("70"))
    end

    # Both transfers hold their source lock before either inserts, so each insert's
    # foreign-key check needs the row the other one has locked.
    it "completes opposite transfers between the same two wallets without deadlocking" do
      fund(user.wallet, 10)
      fund(bob.wallet, 10)
      locked = Queue.new
      release = Queue.new
      allow(Transactions::Transfer).to receive(:create!).and_wrap_original do |original, **args|
        locked << true
        release.pop
        original.call(**args)
      end

      threads = [[user, bob], [bob, user]].map do |from, to|
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            described_class.new(from).transfer(from.wallet.id, target_wallet_id: to.wallet.id,
                                                               amount: BigDecimal("1"))
            :ok
          rescue ActiveRecord::Deadlocked
            :deadlocked
          end
        end
      end
      2.times { locked.pop }
      2.times { release << true }

      expect(threads.map(&:value)).to eq([:ok, :ok])
      expect([user.wallet.balance, bob.wallet.balance]).to eq([BigDecimal("10"), BigDecimal("10")])
    end
  end
end
