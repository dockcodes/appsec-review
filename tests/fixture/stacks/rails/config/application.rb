require_relative "boot"
require "rails/all"

module Shop
  class Application < Rails::Application
    config.load_defaults 8.0
    config.action_dispatch.cookies_serializer = :json
  end
end
