# frozen_string_literal: true
require "addressable/uri"

class LinkRouter
  SOURCES = {
    pf:       /(^|\.)propertyfinder\.ae$/i,
    bayut:    /(^|\.)bayut\.com$/i,
    dubizzle: /(^|\.)dubizzle\.com$/i
  }.freeze

  def self.call(url)
    uri = Addressable::URI.parse(url)
    host = uri.host.to_s.downcase

    case host
    when SOURCES[:pf]
      Parsers::PropertyFinderParser.new(url)
    when SOURCES[:bayut]
      Parsers::BayutParser.new(url)
    when SOURCES[:dubizzle]
      Parsers::DubizzleParser.new(url)
    else
      raise ArgumentError, "Unsupported source host: #{host}"
    end
  end
end