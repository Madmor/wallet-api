# frozen_string_literal: true

require "rails_helper"

RSpec.describe Accounts::SessionService, "#sign_in throttling" do
  include ActiveSupport::Testing::TimeHelpers

  subject(:service) { described_class.new }

  let(:throttled) { [AppService::TooManyRequests, "Too many sign-in attempts, try again later"] }

  before { create_user(email: "alice@example.com", password: "s3cret-pass") }

  def sign_in(email: "alice@example.com", password: "wrong-pass", ip: "10.0.0.1")
    service.sign_in({ email: email, password: password }, ip_address: ip)
  rescue AppService::Unauthenticated
    :refused
  end

  it "refuses an email after five failures, even with the right password" do
    5.times { sign_in(email: "ALICE@example.com") }

    expect { sign_in(password: "s3cret-pass") }.to raise_error(*throttled)
  end

  it "throttles an unknown email the same way, so the answer reveals nothing" do
    5.times { sign_in(email: "ghost@example.com") }

    expect { sign_in(email: "ghost@example.com") }.to raise_error(*throttled)
  end

  it "lets the email in again once the window has passed" do
    5.times { sign_in }

    travel(15.minutes + 1.second) do
      expect(sign_in(password: "s3cret-pass")).to be_a(Session)
    end
  end

  it "resets the email's count after a successful sign-in" do
    4.times { sign_in }
    sign_in(password: "s3cret-pass")
    4.times { sign_in }

    expect(sign_in(password: "s3cret-pass")).to be_a(Session)
  end

  it "keeps counting an IP's failures after one of its sign-ins succeeds" do
    19.times { |index| sign_in(email: "guess-#{index}@example.com") }
    sign_in(password: "s3cret-pass")
    sign_in(email: "guess-last@example.com")

    expect { sign_in(password: "s3cret-pass") }.to raise_error(*throttled)
  end

  it "refuses an IP after twenty failures across emails, but not other IPs" do
    20.times { |index| sign_in(email: "guess-#{index}@example.com") }

    expect { sign_in(password: "s3cret-pass") }.to raise_error(*throttled)
    expect(sign_in(password: "s3cret-pass", ip: "10.0.0.2")).to be_a(Session)
  end
end
