# frozen_string_literal: true

# A sign-in. Only the SHA-256 digest of the bearer token is stored, so a
# leaked table cannot be replayed.
class Session < ApplicationRecord
  TTL = 12.hours
  TOKEN_BYTES = 32

  belongs_to :user

  attr_reader :token

  validates :token_digest, presence: true, uniqueness: true
  validates :expires_at, presence: true

  scope :active, -> { where(revoked_at: nil).where("expires_at > ?", Time.current) }

  def self.digest(token)
    OpenSSL::Digest::SHA256.hexdigest(token.to_s)
  end

  def self.start!(user, ip_address: nil, user_agent: nil)
    token = SecureRandom.urlsafe_base64(TOKEN_BYTES)
    session = user.sessions.create!(
      token_digest: digest(token),
      expires_at: TTL.from_now,
      ip_address: ip_address,
      user_agent: user_agent.to_s.first(255).presence,
    )
    session.instance_variable_set(:@token, token)
    session
  end

  def self.authenticate(token)
    return if token.blank?

    active.includes(:user).find_by(token_digest: digest(token))
  end

  def revoke!
    update!(revoked_at: Time.current)
  end
end
