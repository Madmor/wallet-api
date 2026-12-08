# frozen_string_literal: true

# Demo data: rails db:seed, then sign in with any email below and "password123".
ActiveRecord::Base.transaction do
  alice = User.find_or_create_by!(email: "alice@example.com") do |user|
    user.name = "Alice"
    user.password = "password123"
  end
  bob = User.find_or_create_by!(email: "bob@example.com") do |user|
    user.name = "Bob"
    user.password = "password123"
  end
  User.find_or_create_by!(email: "admin@example.com") do |user|
    user.name = "Admin"
    user.admin = true
    user.password = "password123"
  end

  team = Team.find_or_create_by!(name: "Engineering")
  [alice, bob].each { |member| team.team_memberships.find_or_create_by!(user: member) }
  Stock.find_or_create_by!(symbol: "AAPL") { |stock| stock.name = "Apple Inc." }

  if alice.wallet.transactions.none?
    Transactions::Credit.create!(target_wallet: alice.wallet, amount: 1_000, description: "Seed")
  end
end
