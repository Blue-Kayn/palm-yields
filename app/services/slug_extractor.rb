# frozen_string_literal: true
require "addressable/uri"

class SlugExtractor
  def self.from_pf(url)
    path  = Addressable::URI.parse(url).path.to_s
    seg   = File.basename(path).sub(/\.html\z/, "")
    parts = seg.split("-")
    parts.pop if parts.last&.match?(/^\d+$/)

    # words to drop from the slug
    drop = %w[apartment apartments villa villas townhouse townhouses penthouse
              buy rent for sale sale for rent dubai for]
    tokens = parts.reject { |t| drop.include?(t) }

    building_tokens  = tokens.size >= 2 ? tokens.last(2) : [tokens.last].compact
    community_tokens = tokens[0..-(building_tokens.size + 1)] || []

    {
      community_guess: humanize_tokens(community_tokens),
      building_guess:  humanize_tokens(building_tokens)
    }
  rescue
    { community_guess: nil, building_guess: nil }
  end

  def self.humanize_tokens(tokens)
    tokens.map { |t| t.tr("-", " ").split.map!(&:capitalize).join(" ") }
          .join(" ").squeeze(" ").strip
  end
end
