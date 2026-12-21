ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)

require "bundler/setup" # Set up gems listed in the Gemfile.
# Bootsnap's native cache loader cannot open files when the app path contains
# non-ASCII characters on Windows. Keep it for normal paths and skip it for
# those Windows checkouts; the app still boots normally without the cache.
require "bootsnap/setup" if __dir__.ascii_only? || !Gem.win_platform?
