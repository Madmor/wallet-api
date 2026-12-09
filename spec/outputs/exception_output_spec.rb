# frozen_string_literal: true

require "rails_helper"

RSpec.describe ExceptionOutput do
  def rendered(exception)
    described_class.new(exception).root_json["error"]
  end

  it "hides the message of an unexpected error behind a generic 500" do
    error = RuntimeError.new("PG::Error password=hunter2")

    expect(rendered(error)).to eq("code" => 500, "message" => "Internal server error")
  end

  it "maps lock errors to a 409 without leaking the failed SQL" do
    deadlock = ActiveRecord::Deadlocked.new("PG::TRDeadlockDetected: INSERT INTO ledger")
    lock_timeout = ActiveRecord::LockWaitTimeout.new("PG::LockNotAvailable: SELECT ... FOR UPDATE")
    message = "The wallet is busy with another request, please retry"

    expect([rendered(deadlock), rendered(lock_timeout)])
      .to eq([{ "code" => 409, "message" => message }] * 2)
  end

  it "maps a throttled sign-in to 429 with its own message" do
    error = AppService::TooManyRequests.new("Too many sign-in attempts")

    expect(rendered(error)).to eq("code" => 429, "message" => "Too many sign-in attempts")
  end

  it "keeps the message of a typed client error" do
    expect(rendered(AppService::InsufficientFunds.new("Insufficient funds")))
      .to eq("code" => 422, "message" => "Insufficient funds")
  end
end
