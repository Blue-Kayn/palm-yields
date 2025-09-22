# frozen_string_literal: true
class BuildingMetric < ApplicationRecord
  belongs_to :building,  optional: true
  belongs_to :unit_type, optional: true

  # stats_json:
  # { "adr":{"p10":800,"p25":900,"p50":1000,"p75":1150,"p90":1300},
  #   "occ":{"p10":0.60,"p25":0.68,"p50":0.75,"p75":0.82,"p90":0.88} }

  def adr_p(pct)
    pct = pct.to_s.sub(/^p/, "")
    stats_json.dig("adr", "p#{pct}") || self[:adr_aed]
  end

  def occ_p(pct)
    pct = pct.to_s.sub(/^p/, "")
    stats_json.dig("occ", "p#{pct}") || self[:occupancy_pct]
  end

  def adr_for(scenario)
    p = { "conservative" => 25, "base" => 50, "optimistic" => 75 }[scenario.to_s] || 50
    adr_p(p)
  end

  def occ_for(scenario)
    p = { "conservative" => 25, "base" => 50, "optimistic" => 75 }[scenario.to_s] || 50
    occ_p(p)
  end

  def revenue_for(scenario)
    a = adr_for(scenario); o = occ_for(scenario)
    return nil if a.nil? || o.nil?
    (365 * a.to_f * o.to_f).round
  end

  def revenue_band
    p25 = (365 * adr_p(25).to_f * occ_p(25).to_f).round
    p75 = (365 * adr_p(75).to_f * occ_p(75).to_f).round
    p10 = (365 * adr_p(10).to_f * occ_p(10).to_f).round
    p90 = (365 * adr_p(90).to_f * occ_p(90).to_f).round
    { "mid" => { "lo" => p25, "hi" => p75 }, "wide" => { "lo" => p10, "hi" => p90 } }
  end
end
