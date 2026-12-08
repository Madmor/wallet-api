# frozen_string_literal: true

class CreateTeamsAndStocks < ActiveRecord::Migration[6.1]
  def change
    create_table :teams do |t|
      t.string :name, null: false
      t.timestamps
    end

    create_table :team_memberships do |t|
      t.references :team, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.timestamps
    end
    add_index :team_memberships, [:team_id, :user_id], unique: true

    create_table :stocks do |t|
      t.string :symbol, null: false
      t.string :name, null: false
      t.timestamps
    end
    add_index :stocks, :symbol, unique: true
  end
end
