require "securerandom"

module Tokens
  def self.reset_token
    token = rand(36**20).to_s(36)
    token
  end

  def self.reset_token_safe
    token = SecureRandom.urlsafe_base64(32)
    token
  end

  def self.valid?(token, expected_token)
    return false if token != expected_token
    Rack::Utils.secure_compare(token, expected_token)
  end
end
