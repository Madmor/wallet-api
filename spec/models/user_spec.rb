# frozen_string_literal: true

require "rails_helper"

RSpec.describe User do
  describe "#authenticate" do
    let(:user) { create_user(email: "Alice@Example.com", password: "s3cret-pass") }

    it "returns the user for the right password" do
      expect(user.authenticate("s3cret-pass")).to eq(user)
    end

    it "returns false for a wrong password" do
      expect(user.authenticate("wrong-pass")).to be(false)
    end

    it "stores a salted PBKDF2 digest, never the password" do
      expect(user.password_digest).to start_with("pbkdf2_sha256$")
      expect(user.password_digest).not_to include("s3cret-pass")
    end

    it "normalizes the email for lookup" do
      user

      expect(described_class.lookup_by_email(" ALICE@example.COM ")).to eq(user)
    end
  end

  it "requires a password of at least 8 characters" do
    user = described_class.new(name: "A", email: "a@example.com", password: "short")

    expect(user).not_to be_valid
    expect(user.errors.full_messages).to eq(["Password is too short (minimum is 8 characters)"])
  end
end
