# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Sessions" do
  let!(:user) { create_user(name: "Alice", email: "alice@example.com", password: "s3cret-pass") }

  describe "POST /sessions" do
    it "signs in and returns a bearer token" do
      post "/sessions", params: { email: "alice@example.com", password: "s3cret-pass" }, as: :json

      body = response.parsed_body["data"]
      expect(response).to have_http_status(:created)
      expect(body.keys).to eq(["token", "token_type", "expires_at", "user"])
      expect(body["user"]).to eq(
        "id" => user.id, "name" => "Alice", "email" => "alice@example.com",
        "admin" => false, "wallet_id" => user.wallet.id
      )
    end

    it "returns 401 for bad credentials" do
      post "/sessions", params: { email: "alice@example.com", password: "wrong-pass" }, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body).to eq("error" => { "code" => 401,
                                                      "message" => "Invalid email or password" })
    end

    it "returns 429 once an email has failed too often" do
      5.times do
        post "/sessions", params: { email: "alice@example.com", password: "wrong-pass" }, as: :json
      end

      post "/sessions", params: { email: "alice@example.com", password: "s3cret-pass" }, as: :json

      expect(response).to have_http_status(:too_many_requests)
      expect(response.parsed_body["error"]["message"])
        .to eq("Too many sign-in attempts, try again later")
    end

    it "returns 422 when a field is missing" do
      post "/sessions", params: { email: "alice@example.com" }, as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body["error"]["message"]).to eq("Password can't be blank")
    end
  end

  describe "DELETE /sessions" do
    it "signs out, after which the token stops working" do
      headers = auth_headers(user)

      delete "/sessions", headers: headers
      get "/me", headers: headers

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "GET /me" do
    it "requires a token" do
      get "/me"

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body["error"]["message"]).to eq("Missing or invalid access token")
    end
  end
end
