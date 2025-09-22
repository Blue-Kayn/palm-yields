# frozen_string_literal: true

# Hardened headless HTML renderer (no PF API).
# Uses Ferrum/Chrome with anti-bot evasions and UAE locale/timezone.
#
# ENV you can set:
#   CHROME_PATH           -> absolute path to Chrome/Chromium
#   HEADLESS_SCRAPER=1    -> enable headless path in PropertyFinder
#
# Optional (external gateway or provider handled in PropertyFinder):
#   SCRAPE_GATEWAY_URL    -> http(s)://your-render-gateway/render?url=...
#
module Portal
  class HeadlessRenderer
    DEFAULT_TIMEOUT = 30

    def self.render(url, ua: nil)
      require "ferrum"

      browser = Ferrum::Browser.new(
        headless: true,
        window_size: [1366, 900],
        process_timeout: DEFAULT_TIMEOUT,
        timeout: DEFAULT_TIMEOUT,
        browser_path: ENV["CHROME_PATH"],
        pending_connection_errors: false,
        slowmo: 0.0
      )

      begin
        page = browser.create_page

        # Realistic desktop UA (keep in sync periodically)
        ua ||= "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "\
               "(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"

        # Spoof UA/locale/timezone early
        page.command("Emulation.setUserAgentOverride", userAgent: ua)
        page.command("Emulation.setLocaleOverride", locale: "en-GB")
        page.command("Emulation.setTimezoneOverride", timezoneId: "Asia/Dubai")

        # Extra request headers
        page.headers.set(
          "User-Agent" => ua,
          "Accept-Language" => "en-GB,en;q=0.9",
          "Sec-CH-UA-Platform" => "\"Windows\""
        )

        # Evasions BEFORE any page scripts run
        page.command("Page.addScriptToEvaluateOnNewDocument", source: <<~JS)
          // webdriver flag
          Object.defineProperty(navigator, 'webdriver', { get: () => undefined });

          // languages
          Object.defineProperty(navigator, 'languages', { get: () => ['en-GB','en'] });

          // plugins
          Object.defineProperty(navigator, 'plugins', { get: () => [1,2,3,4,5] });

          // Chrome headless WebGL hints
          const getParameter = WebGLRenderingContext.prototype.getParameter;
          WebGLRenderingContext.prototype.getParameter = function(param){
            if (param === 37445) return 'Intel Inc.';               // UNMASKED_VENDOR_WEBGL
            if (param === 37446) return 'Intel Iris OpenGL Engine'; // UNMASKED_RENDERER_WEBGL
            return getParameter.apply(this, arguments);
          };
        JS

        page.go_to(url, timeout: DEFAULT_TIMEOUT)

        # Try to accept cookie gates if present (best-effort)
        begin
          node = page.at_xpath("//button[contains(translate(., 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'),'accept')]")
          node&.click
        rescue StandardError
          # ignore
        end

        # Wait for a signal that real DOM is there
        page.wait_for(timeout: DEFAULT_TIMEOUT) do
          page.at_css("[data-testid='listing-summary']") ||
            page.at_css("script[type='application/ld+json']") ||
            page.at_css("h1")
        end

        [page.content, { note: "headless", phase: "ok" }, false]
      rescue Ferrum::TimeoutError => e
        [nil, { note: "headless", error: "TimeoutError", message: e.message }, false]
      rescue StandardError => e
        [nil, { note: "headless", error: e.class.name, message: e.message }, false]
      ensure
        browser&.quit
      end
    end
  end
end

