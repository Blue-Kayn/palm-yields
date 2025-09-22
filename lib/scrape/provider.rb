# lib/scrape/provider.rb
# frozen_string_literal: true

require "uri"
require "cgi"

module Scrape
  class Provider
    HEADERS = {
      "Accept" => "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8",
      "Accept-Language" => "en-GB,en;q=0.9,ar;q=0.8",
      "Cache-Control" => "no-cache",
      "Pragma" => "no-cache",
      "Upgrade-Insecure-Requests" => "1",
      "DNT" => "1"
    }.freeze

    def initialize(url)
      @url = url.to_s
      @cfg = Rails.application.config.x
    end

    # Returns [body, meta_hash] or [nil, meta_hash] on error
    def fetch
      if @cfg.scrape_gateway_url.present?
        return via_gateway
      end

      case @cfg.scrape_provider&.downcase
      when "scraperapi"
        via_scraperapi
      when "scrapingbee"
        via_scrapingbee
      else
        [nil, { note: "provider", error: "disabled" }]
      end
    rescue => e
      [nil, { note: "provider", error: e.class.name, message: e.message }]
    end

    private

    def via_gateway
      base = @cfg.scrape_gateway_url.to_s
      uri  = "#{base}?url=#{CGI.escape(@url)}"
      http_get(uri)
    end

    def via_scraperapi
      key = @cfg.scrape_api_key.to_s
      raise "SCRAPE_API_KEY missing for ScraperAPI" if key.empty?
      country = (@cfg.scrape_country.presence || "ae")
      # Docs: https://www.scraperapi.com/documentation/
      uri = "https://api.scraperapi.com/?api_key=#{CGI.escape(key)}" \
            "&url=#{CGI.escape(@url)}" \
            "&render=true&country_code=#{CGI.escape(country)}" \
            "&keep_headers=true&device_type=desktop&premium=true&stealth=true"
      http_get(uri)
    end

    def via_scrapingbee
      key = @cfg.scrape_api_key.to_s
      raise "SCRAPE_API_KEY missing for ScrapingBee" if key.empty?
      country = (@cfg.scrape_country.presence || "ae")
      # Docs: https://www.scrapingbee.com/documentation/
      uri = "https://app.scrapingbee.com/api/v1/?api_key=#{CGI.escape(key)}" \
            "&url=#{CGI.escape(@url)}" \
            "&render_js=True&country_code=#{CGI.escape(country)}" \
            "&premium_proxy=True&stealth_proxy=True&block_ads=True"
      http_get(uri)
    end

    def http_get(uri_str)
      body = nil
      meta = {}

      begin
        require "faraday"
        resp = Faraday.get(uri_str, nil, HEADERS)
        body = resp.body.to_s
        meta = { code: resp.status, headers: (resp.headers || {}).to_h.slice("content-type") }
      rescue LoadError
        require "net/http"
        require "openssl"
        uri  = URI.parse(uri_str)
        http = Net::HTTP.new(uri.host, uri.port)
        http.use_ssl = uri.scheme == "https"
        http.verify_mode = OpenSSL::SSL::VERIFY_NONE
        req  = Net::HTTP::Get.new(uri.request_uri, HEADERS)
        res  = http.request(req)
        body = res.body.to_s
        meta = { code: res.code.to_i, headers: { "content-type" => res["content-type"] } }
      end

      [body, meta]
    end
  end
end
