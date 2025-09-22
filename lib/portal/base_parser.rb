# frozen_string_literal: true

require "uri"

module Portal
  class BaseParser
    # Safe node->string
    def safe_text(node)
      t = node&.text
      t.is_a?(String) ? t.strip.gsub(/\s+/, " ") : nil
    end

    # Forgiving AED parser
    def parse_money(s)
      str = s.to_s
      num = str.scan(/[\d,]+(?:\.\d+)?/).first
      num ? num.delete(",").to_f.round : nil
    end

    def int_or_nil(s)
      s.to_s[/\d+/]&.to_i
    end

    # Break the slug into tokens and strip extensions like .html
    def slug_parts(url)
      path = URI(url).path rescue ""
      base = File.basename(path)
      base = base.sub(/\.\w+\z/, "") # drop .html or similar
      base.split("-")
    end

    # Find a numeric id anywhere in the slug
    def id_from_url(url)
      parts = slug_parts(url)
      parts.find { |x| x =~ /^\d+$/ } || parts.map { |x| x[/\d+/] }.compact.last
    end
  end
end
