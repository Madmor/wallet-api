# frozen_string_literal: true

require "rails_helper"

RSpec.describe Session do
  let(:user) { create_user }

  it "stores only the digest of the token" do
    session = described_class.start!(user)

    expect(session.token_digest).to eq(described_class.digest(session.token))
    expect(described_class.where(token_digest: session.token).count).to eq(0)
  end

  it "authenticates an active token" do
    session = described_class.start!(user)

    expect(described_class.authenticate(session.token)).to eq(session)
  end

  it "rejects revoked and expired tokens" do
    revoked = described_class.start!(user).tap(&:revoke!)
    expired = described_class.start!(user)
    expired.update!(expires_at: 1.minute.ago)

    expect(described_class.authenticate(revoked.token)).to be_nil
    expect(described_class.authenticate(expired.token)).to be_nil
    expect(described_class.authenticate("")).to be_nil
  end
end
