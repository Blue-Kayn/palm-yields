# frozen_string_literal: true
require "csv"
class DataImporter
  def initialize(dataset_key)
    @dataset_key = dataset_key
    @cfg = manifest.fetch("datasets").fetch(dataset_key)
    @model = @cfg.fetch("model").constantize
    @path  = Rails.root.join(@cfg.fetch("path"))
    @map   = @cfg.fetch("mapping")
  end

  def call
    rows = []
    CSV.foreach(@path, headers: true) do |row|
      rows << transform(row.to_h)
    end
    @model.upsert_all(rows, unique_by: :idx_unit_metrics_dedupe) unless rows.empty?
  end

  private

  def manifest
    @manifest ||= YAML.load_file(Rails.root.join("config/data_manifest.yml"))
  end

  def transform(h)
    out = {}
    @map.each { |model_attr, csv_key| out[model_attr] = h[csv_key] }

    out["adr"]               = to_dec(out["adr"])
    out["occupancy_pct"]     = to_int(out["occupancy_pct"])
    out["bedrooms"]          = to_int(out["bedrooms"])
    out["bathrooms"]         = to_dec(out["bathrooms"])
    out["accommodates"]      = to_int(out["accommodates"])
    out["days_available"]    = to_int(out["days_available"])
    out["revenue_potential"] = to_int(out["revenue_potential"])
    out["snapshot_on"]       = Date.parse(out["snapshot_on"].to_s)

    out.symbolize_keys
  end

  def to_int(v)
    return if v.nil?
    v.to_s.strip.gsub(/[^\d]/, "").to_i
  end

  def to_dec(v)
    return if v.nil?
    BigDecimal(v.to_s.strip.gsub(",", ""))
  end
end
