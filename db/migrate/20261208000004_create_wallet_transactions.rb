# frozen_string_literal: true

class CreateWalletTransactions < ActiveRecord::Migration[6.1]
  def change
    create_table :wallet_transactions do |t|
      t.string :type, null: false
      t.references :source_wallet, foreign_key: { to_table: :wallets }
      t.references :target_wallet, foreign_key: { to_table: :wallets }
      t.decimal :amount, precision: 20, scale: 2, null: false
      t.string :description
      t.references :performed_by, foreign_key: { to_table: :users }
      t.datetime :created_at, null: false

      t.check_constraint "amount > 0", name: "wallet_transactions_amount_positive"
      t.check_constraint <<~SQL.squish, name: "wallet_transactions_wallets_match_type"
        (type = 'Transactions::Credit'
          AND source_wallet_id IS NULL AND target_wallet_id IS NOT NULL)
        OR (type = 'Transactions::Debit'
          AND source_wallet_id IS NOT NULL AND target_wallet_id IS NULL)
        OR (type = 'Transactions::Transfer'
          AND source_wallet_id IS NOT NULL AND target_wallet_id IS NOT NULL
          AND source_wallet_id <> target_wallet_id)
      SQL
    end
  end
end
