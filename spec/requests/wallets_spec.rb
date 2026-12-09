# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Wallets" do
  let(:user) { create_user(name: "Alice") }
  let(:bob) { create_user(name: "Bob") }
  let(:headers) { auth_headers(user) }
  let(:admin_headers) { auth_headers(create_user(name: "Root", admin: true)) }

  def post_json(path, params, as: headers)
    post path, params: params, headers: as, as: :json
  end

  def error_message
    response.parsed_body["error"]["message"]
  end

  describe "GET /wallets" do
    it "lists the user's own and team wallets with summed balances" do
      team = create_team(name: "Ops", members: [user])
      create_team(name: "Not mine")
      fund(team.wallet, "7.5")

      get "/wallets", headers: headers

      wallets = response.parsed_body["data"]
      expect(wallets.map { |wallet| wallet.values_at("owner_name", "balance") })
        .to eq([["Alice", "0.00"], ["Ops", "7.50"]])
      expect(wallets.first).to eq(
        "id" => user.wallet.id, "owner_type" => "User", "owner_id" => user.id,
        "owner_name" => "Alice", "balance" => "0.00"
      )
    end
  end

  describe "GET /wallets/:id" do
    it "returns 403 for someone else's wallet" do
      get "/wallets/#{bob.wallet.id}", headers: headers

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "money movement" do
    let(:wallet_path) { "/wallets/#{user.wallet.id}" }

    it "deposits, withdraws, transfers and reports the summed balance" do
      post_json "#{wallet_path}/deposits", { amount: "100.00" }, as: admin_headers
      expect(response).to have_http_status(:created)
      expect(response.parsed_body["data"])
        .to include("type" => "credit", "amount" => "100.00", "source_wallet_id" => nil)

      post_json "#{wallet_path}/withdrawals", amount: 25.5
      expect(response.parsed_body["data"])
        .to include("type" => "debit", "amount" => "25.50", "target_wallet_id" => nil)

      post_json "#{wallet_path}/transfers", amount: "10", target_wallet_id: bob.wallet.id
      expect(response.parsed_body["data"])
        .to include("type" => "transfer", "target_wallet_id" => bob.wallet.id)

      get wallet_path, headers: headers
      expect(response.parsed_body["data"]["balance"]).to eq("64.50")
      expect(bob.wallet.balance).to eq(BigDecimal("10"))
    end

    it "returns 403 when a non-admin deposits, even into their own wallet" do
      post_json "#{wallet_path}/deposits", amount: "100.00"

      expect(response).to have_http_status(:forbidden)
      expect(user.wallet.balance).to eq(BigDecimal("0"))
    end

    it "returns 403 for a withdrawal from someone else's wallet" do
      fund(bob.wallet, 10)

      post_json "/wallets/#{bob.wallet.id}/withdrawals", amount: "1"

      expect(response).to have_http_status(:forbidden)
      expect(bob.wallet.balance).to eq(BigDecimal("10"))
    end

    it "replays a request repeated with the same Idempotency-Key" do
      fund(user.wallet, 50)
      retry_headers = headers.merge("Idempotency-Key" => "withdraw-1")

      2.times { post_json "#{wallet_path}/withdrawals", { amount: "50" }, as: retry_headers }
      replayed_status = response.status
      post_json "#{wallet_path}/withdrawals", { amount: "49" }, as: retry_headers

      expect(replayed_status).to eq(200)
      expect(response).to have_http_status(:unprocessable_entity)
      expect(error_message).to eq("Idempotency-Key was already used for a different request")
      expect(user.wallet.balance).to eq(BigDecimal("0"))
    end

    it "ignores an idempotency_key sent in the body" do
      fund(user.wallet, 2)

      2.times { post_json "#{wallet_path}/withdrawals", amount: "1", idempotency_key: "body" }

      expect(Transactions::Debit.pluck(:idempotency_key)).to eq([nil, nil])
    end

    it "returns 422 on insufficient funds" do
      post_json "#{wallet_path}/withdrawals", amount: "1"

      expect(response).to have_http_status(:unprocessable_entity)
      expect(error_message).to eq("Insufficient funds")
    end

    it "returns 422 for a malformed amount" do
      post_json "#{wallet_path}/deposits", amount: "ten"

      expect(response).to have_http_status(:unprocessable_entity)
      expect(error_message).to eq("Amount must be a valid decimal")
    end

    it "returns 422 for a negative amount" do
      post_json "#{wallet_path}/deposits", { amount: "-1" }, as: admin_headers

      expect(error_message).to eq("Amount must be greater than 0")
    end

    it "returns 422 for sub-cent precision instead of rounding it" do
      post_json "#{wallet_path}/deposits", { amount: "1.005" }, as: admin_headers

      expect(error_message).to eq("Amount must have at most 2 decimal places")
      expect(user.wallet.balance).to eq(BigDecimal("0"))
    end
  end

  describe "GET /wallets/:id/transactions" do
    it "lists rows with their signed effect on the wallet and paginates" do
      fund(user.wallet, 20)
      Transactions::Transfer.create!(
        source_wallet: user.wallet, target_wallet: bob.wallet, amount: 5,
      )

      get "/wallets/#{user.wallet.id}/transactions", params: { limit: 1 }, headers: headers

      body = response.parsed_body
      expect(body["data"].map { |row| row.values_at("type", "signed_amount") })
        .to eq([["transfer", "-5.00"]])
      expect(body["pagination"])
        .to eq("limit" => 1, "offset" => 0, "next_offset" => 1, "prev_offset" => nil)
    end

    it "rejects an unknown type filter" do
      get "/wallets/#{user.wallet.id}/transactions", params: { type: "refund" }, headers: headers

      expect(error_message).to eq("Type must be one of: credit, debit, transfer")
    end
  end
end
