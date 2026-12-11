require_relative "boot"

require "active_record/railtie"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)
require "radiant_page_copy"

module Dummy
  class Application < Rails::Application
    config.load_defaults Rails::VERSION::STRING.to_f
    config.eager_load = false
    config.hosts.clear
  end
end
