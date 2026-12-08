# frozen_string_literal: true

module V1
  class TransferInput < DepositInput
    required(:target_wallet_id).integer
  end
end
