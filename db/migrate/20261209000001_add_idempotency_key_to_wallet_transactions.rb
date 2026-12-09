# frozen_string_literal: true

class AddIdempotencyKeyToWalletTransactions < ActiveRecord::Migration[6.1]
  def change
    add_column :wallet_transactions, :idempotency_key, :string
    # A key is unique per performing user (the default name exceeds 63 characters).
    add_index :wallet_transactions, [:performed_by_id, :idempotency_key],
              unique: true,
              where: "idempotency_key IS NOT NULL",
              name: "index_wallet_transactions_on_performer_and_idempotency_key"
  end
end
