require "active_support/core_ext/integer/time"

Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = ENV["CI"].present?
  config.active_support.deprecation = :raise
  config.active_support.test_order = :random
end
