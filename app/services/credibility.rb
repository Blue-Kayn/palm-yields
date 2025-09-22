# frozen_string_literal: true
class Credibility
  def self.score(metric:, building_match_conf: 0.95, size_aligned: true, updated_recently: true)
    s = 0
    s += 40 if metric.sample_count.to_i >= 20
    band = metric.occ_high.to_f - metric.occ_low.to_f
    s += 25 if band <= 0.15
    s += 20 if updated_recently
    s += 10 if building_match_conf > 0.9
    s += 5  if size_aligned
    s
  end

  def self.light(score)
    return "green" if score >= 80
    return "amber" if score >= 55
    "red"
  end
end
