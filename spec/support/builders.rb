# frozen_string_literal: true

module Builders
  PASSWORD = "correct-horse-battery"

  def create_user(name: "Alice", email: nil, admin: false, password: PASSWORD)
    email ||= "#{name.downcase.tr(" ", ".")}-#{SecureRandom.hex(3)}@example.com"
    User.create!(name: name, email: email, admin: admin, password: password)
  end

  def create_team(name: "Platform", members: [])
    team = Team.create!(name: name)
    members.each { |member| team.team_memberships.create!(user: member) }
    team
  end

  def create_stock(symbol: "AAPL", name: "Apple Inc.")
    Stock.create!(symbol: symbol, name: name)
  end

  def fund(wallet, amount)
    Transactions::Credit.create!(target_wallet: wallet, amount: amount)
  end

  def auth_headers(user)
    { "Authorization" => "Bearer #{Session.start!(user).token}" }
  end
end

RSpec.configure do |config|
  config.include Builders
end
