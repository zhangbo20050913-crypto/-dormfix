require "test_helper"

# Capybara 3.40 asks Chrome 158 to clear storage for origin "*", which that
# Chrome release rejects. Regular storage reset already clears cookies for the
# single application origin, so keep the reset without that extra CDP call.
module ChromeResetWithoutWildcardOrigin
  def reset!
    return unless @browser

    switch_to_window(window_handles.first)
    window_handles.slice(1..).each { |window| close_window(window) }

    timer = Capybara::Helpers.timer(expire_in: 10)
    begin
      delete_all_cookies
      @browser.navigate.to("about:blank")
      wait_for_empty_page(timer)
    rescue *unhandled_alert_errors
      accept_unhandled_reset_alert
      retry
    end
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWithoutWildcardOrigin)
Capybara.default_set_options = { rapid: false }
Capybara.default_max_wait_time = 6

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1440, 1100 ] do |options|
    options.add_option("goog:loggingPrefs", { browser: "ALL" })
  end
end
