# frozen_string_literal: true

require "rails_helper"

RSpec.describe ApplicationInput do
  it "drops keys the input does not declare" do
    input = V1::DepositInput.new("amount" => "1.50", "admin" => true, "performed_by_id" => 9)

    expect(input.output).to eq(amount: BigDecimal("1.50"))
  end

  it "treats a string that is empty once stripped as missing" do
    input = V1::StockPriceInput.new("symbol" => "   ")

    expect(input).not_to be_valid
    expect(input.errors.full_messages).to eq(["Symbol can't be blank"])
  end

  it "leaves an optional whitespace-only string out of the output" do
    input = V1::DepositInput.new("amount" => "1", "description" => "  ")

    expect(input.output).to eq(amount: BigDecimal("1"))
  end

  it "still reports a value that cannot be coerced as invalid" do
    input = V1::DepositInput.new("amount" => "ten")

    expect(input).not_to be_valid
    expect(input.errors.full_messages).to eq(["Amount must be a valid decimal"])
  end
end
