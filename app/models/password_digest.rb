# frozen_string_literal: true

# PBKDF2-HMAC-SHA256 from the standard library (no bcrypt gem).
# Format: "pbkdf2_sha256$<iterations>$<base64 salt>$<base64 hash>".
module PasswordDigest
  ALGORITHM = "pbkdf2_sha256"
  ITERATIONS = Rails.env.test? ? 1_000 : 210_000
  SALT_BYTES = 16
  KEY_BYTES = 32

  def self.create(plain, iterations: ITERATIONS)
    salt = SecureRandom.random_bytes(SALT_BYTES)
    hash = derive(plain, salt, iterations)
    [ALGORITHM, iterations, Base64.strict_encode64(salt), Base64.strict_encode64(hash)].join("$")
  end

  def self.verify(digest, plain)
    algorithm, iterations, salt, expected = digest.to_s.split("$")
    return false unless algorithm == ALGORITHM && plain.is_a?(String)

    actual = derive(plain, Base64.strict_decode64(salt), Integer(iterations, 10))
    ActiveSupport::SecurityUtils.secure_compare(actual, Base64.strict_decode64(expected))
  rescue ArgumentError
    false
  end

  def self.derive(plain, salt, iterations)
    OpenSSL::KDF.pbkdf2_hmac(
      plain.to_s,
      salt: salt,
      iterations: iterations,
      length: KEY_BYTES,
      hash: "sha256",
    )
  end
end
