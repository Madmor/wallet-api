# frozen_string_literal: true

require "rails_helper"

RSpec.describe Accounts::SessionService do
  subject(:service) { described_class.new }

  let!(:user) { create_user(email: "alice@example.com", password: "s3cret-pass") }

  it "starts a session for valid credentials" do
    session = service.sign_in({ email: "ALICE@example.com", password: "s3cret-pass" },
                              ip_address: "127.0.0.1")

    expect(session.user).to eq(user)
    expect(Session.authenticate(session.token)).to eq(session)
  end

  it "gives the same error for a wrong password and an unknown email" do
    expect { service.sign_in(email: "alice@example.com", password: "nope-nope") }
      .to raise_error(AppService::Unauthenticated, "Invalid email or password")
    expect { service.sign_in(email: "ghost@example.com", password: "nope-nope") }
      .to raise_error(AppService::Unauthenticated, "Invalid email or password")
  end

  it "revokes the session on sign out" do
    session = Session.start!(user)

    service.sign_out(session)

    expect(Session.authenticate(session.token)).to be_nil
  end
end
