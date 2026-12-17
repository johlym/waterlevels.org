require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # Turn on fragment caching in view templates.
  config.action_controller.perform_caching = true

  # Cache assets for far-future expiry since they are all digest stamped.
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :local

  # Assume all access to the app is happening through a SSL-terminating reverse proxy.
  config.assume_ssl = true

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  config.force_ssl = true

  # Skip http-to-https redirect for the default health check endpoint.
  config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  # Log to STDOUT. Request id tagging + Lograge JSON formatting are installed
  # by config/initializers/lograge.rb (lib/app_logging.rb).
  config.log_tags = [ :request_id ]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)

  # Change to "debug" to log everything (including potentially personally-identifiable information!).
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  require Rails.root.join("lib/redis_config")
  config.cache_store = :redis_cache_store, RedisConfig.cache_options
  config.active_job.queue_adapter = :sidekiq

  config.action_mailer.raise_delivery_errors = true
  config.action_mailer.perform_caching = false
  # Canonical host is waterpulse.org. Keep waterlevels.org and www.waterlevels.org
  # as path-preserving redirects to that host. Do not drop those redirects.
  config.action_mailer.default_url_options = {
    host: ENV.fetch("APP_HOST", "waterpulse.org"),
    protocol: "https"
  }
  # Delivery method + Bento keys: config/initializers/action_mailer_bento.rb

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [ :id ]

  # Send SQLCommenter tags to PlanetScale, including
  # release='Release <HEROKU_RELEASE_VERSION>'. Enabling query log tags also
  # disables prepared statements; the PlanetScale pooler already requires that.
  config.active_record.query_log_tags_enabled = true
  config.active_record.query_log_tags_format = :sqlcommenter

  if ENV["APP_HOST"].present?
    host = ENV["APP_HOST"].to_s.strip.downcase.delete_prefix("https://").delete_prefix("http://").split("/").first
    config.hosts << host
    config.hosts << "www.#{host}" unless host.start_with?("www.")
    config.host_authorization = { exclude: ->(request) { request.path == "/up" } }
  end
end
