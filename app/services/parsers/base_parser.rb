# frozen_string_literal: true
require "httparty"
require "nokogiri"

module Parsers
  class BaseParser
    DEFAULT_HEADERS = {
      "User-Agent" => "Mozilla/5.0 (Windows NT 10.0; Win64; x64)",
      "Accept" => "text/html,application/xhtml+xml"
    }.freeze

    attr_reader :url, :doc

    def initialize(url)
      @url = url
    end

    # Fetch HTML once and memoize Nokogiri doc
    def fetch!
      return self if @doc
      resp = HTTParty.get(url, headers: DEFAULT_HEADERS, timeout: 12)
      raise "HTTP #{resp.code} for #{url}" unless resp.success?
      @doc = Nokogiri::HTML(resp.body)
      self
    end

    # Subclasses MUST implement
    def parse!
      raise NotImplementedError
    end

    protected

    def text_at(css)
      node = doc.at_css(css)
      node&.text&.strip
    end

    def integer_from(text)
      s = text.to_s.gsub(/[^\d]/, "")
      s.empty? ? nil : s.to_i
    end

    def decimal_from(text)
      s = text.to_s.gsub(/[^\d\.]/, "")
      s.empty? ? nil : s.to_f
    end
  end
end
