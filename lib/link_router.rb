# frozen_string_literal: true

class LinkRouter
  def self.call(url)
    case URI(url).host
    when /propertyfinder\.(ae|qa|bh|eg|sa)$/i
      Portal::PropertyFinder.new(url)
    else
      raise ArgumentError, "Unsupported link: #{url}"
    end
  end
end
