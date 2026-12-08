# frozen_string_literal: true

module V1
  class UserOutput < ApiOutput
    def format
      {
        id: @object.id,
        name: @object.name,
        email: @object.email,
        admin: @object.admin,
        wallet_id: @object.wallet&.id,
      }
    end
  end
end
