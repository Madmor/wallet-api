# frozen_string_literal: true

module V1
  class WalletOutput < ApiOutput
    def format
      {
        id: @object.id,
        owner_type: @object.owner_type,
        owner_id: @object.owner_id,
        owner_name: @object.owner.try(:name),
        balance: money(@object.balance),
      }
    end
  end
end
