Devise.setup do |config|
  config.expire_all_remember_me_on_sign_out = false
  config.remember_for = 2.years
  config.sign_in_after_reset_password = true
  config.paranoid = true
end
