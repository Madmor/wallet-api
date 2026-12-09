# frozen_string_literal: true

class CreateSignInFailures < ActiveRecord::Migration[6.1]
  def change
    create_table :sign_in_failures do |t|
      t.string :throttle_key, null: false
      t.datetime :created_at, null: false
      t.index [:throttle_key, :created_at]
    end
  end
end
