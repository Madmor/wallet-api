# frozen_string_literal: true

class User < ApplicationRecord
  include Walletable

  has_many :team_memberships, dependent: :destroy
  has_many :teams, through: :team_memberships
  has_many :sessions, dependent: :destroy

  attr_reader :password

  validates :name, presence: true
  validates :email, presence: true,
                    format: { with: URI::MailTo::EMAIL_REGEXP },
                    uniqueness: { case_sensitive: false }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :password_digest, presence: true

  before_validation { self.email = email.to_s.strip.downcase.presence }

  def self.lookup_by_email(email)
    find_by(email: email.to_s.strip.downcase)
  end

  def password=(plain)
    @password = plain
    self.password_digest = plain.nil? ? nil : PasswordDigest.create(plain)
  end

  def authenticate(plain)
    PasswordDigest.verify(password_digest, plain) ? self : false
  end

  def member_of?(team)
    team_memberships.exists?(team_id: team.id)
  end
end
