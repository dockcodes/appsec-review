Rails.application.configure do
  config.force_ssl = false
  config.consider_all_requests_local = true
  config.action_controller.allow_forgery_protection = false
  # config.hosts = ["shop.example.com"]
end
