# frozen_string_literal: true

class Team < ApplicationRecord
  include Walletable

  has_many :team_memberships, dependent: :destroy
  has_many :members, through: :team_memberships, source: :user

  validates :name, presence: true
end
