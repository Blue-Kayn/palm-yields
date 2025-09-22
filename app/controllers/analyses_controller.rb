# app/controllers/analyses_controller.rb
# frozen_string_literal: true

class AnalysesController < ApplicationController
  protect_from_forgery unless: -> { request.format.json? || request.path == "/analyze_link" }

  # POST /analyses (JSON)
  def create
    url  = params.require(:url)
    mode = (params[:mode].presence || "sublease").to_s

    facts = Portal::PropertyFinder.fetch(url, mode: mode)

    render json: { listing: facts.to_h }
  rescue ActionController::ParameterMissing => e
    render json: { error: e.message }, status: :bad_request
  rescue => e
    Rails.logger.error("[analyses#create] #{e.class}: #{e.message}")
    render json: { error: "Unable to analyze link right now." }, status: :unprocessable_entity
  end

  # GET /analyses/:id
  def show
    @analysis = Analysis.find(params[:id])
    @scraped_listing = @analysis.scraped_listing
  end

  # Paste PF/Bayut/Dubizzle link → scrape → match → snapshot/econ → save → redirect
  # POST /analyze_link
  def analyze_link
    url  = params[:url].to_s.strip
    mode = (params[:mode].presence || "r2r").to_s
    scen = (params[:scenario].presence || "base").to_s

    parsed = {}
    begin
      parser = LinkRouter.call(url)
      parsed = parser.parse # << use parse (not parse!)
    rescue => e
      Rails.logger.warn("[analyze_link] parser error for #{url}: #{e.class}: #{e.message}")
      parsed = {}
    end

    sl = ScrapedListing.create!(
      source:          parsed[:source] || guess_source_from(url),
      external_id:     parsed[:external_id],
      url:             url,
      title:           parsed[:title] || "Property",
      building_guess:  parsed[:building_guess],
      bedrooms_guess:  parsed[:bedrooms_guess],   # may be nil now (no default)
      bathrooms_guess: parsed[:bathrooms_guess],
      size_sqft:       parsed[:size_sqft],
      price_aed:       parsed[:price_aed],
      rent_aed:        parsed[:rent_aed],
      parsed_json:     parsed,
      status:          "parsed"
    )

    # Building match (DB object if we can)
    building = find_building(sl.building_guess)
    sl.update!(status: (building ? "matched" : "error"), matched_building: building)

    # ---- derive/normalize unit type & building (with robust fallbacks) ----
    bedrooms     = (params[:bedrooms_guess].presence || parsed[:bedrooms_guess]).presence
    unit_type    = bedrooms ? find_unit_type_for_bedrooms(bedrooms.to_i) : nil
    unit_type_str = unit_type ? unit_type_label(unit_type, bedrooms.to_i) : nil

    # Fallback so snapshots show up even when page didn’t give bedrooms
    if unit_type_str.blank?
      unit_type_str = "1BR"
      unit_type   ||= find_unit_type_for_bedrooms(1)
    end

    # Canonicalize building name for matching snapshot rows (e.g., “Seven Palm Jumeirah”)
    pf_building = normalize_building(building&.name || sl.building_guess)

    # Snapshot uses canonical strings; valuation metric requires actual DB objects
    snapshot = lookup_snapshot(building: pf_building, unit_type: unit_type_str)
    metric   = (building && unit_type) ? find_metric(building, unit_type) : nil

    # ---- inputs & valuation ----
    annual_rent = first_number(
      parsed[:rent_aed],
      params[:annual_rent_aed],
      monthly_to_annual(params[:monthly_rent_aed] || params[:monthly_rent])
    )

    inputs = {
      annual_rent_aed:         annual_rent.to_i,
      price_aed:               number_or_nil(params[:price_aed]),
      service_charge_aed_year: number_or_nil(params[:service_charge_aed_year]),
      mgmt_fee_pct:            number_or_nil(params[:mgmt_fee_pct])
    }.compact

    engine_outputs =
      if metric
        ValuationEngine.call(mode: mode, building_metric: metric, inputs: inputs, scenario: scen)
      else
        { warning: "No BuildingMetric found; showing snapshot context only." }
      end

    fallback_gross = engine_outputs.is_a?(Hash) ? engine_outputs[:gross_revenue].to_i : 0
    gross_rev = (snapshot&.dig(:mean).to_i.nonzero? || fallback_gross).to_i
    r2r = build_r2r_breakdown(gross_revenue_aed: gross_rev, annual_rent_aed: inputs[:annual_rent_aed] || 0)

    cred = 50
    cred += 20 if snapshot.present?
    cred += 15 if annual_rent.to_i.positive?
    light = decide_light(engine_outputs: engine_outputs, r2r: r2r)

    outputs = {
      listing: {
        source:           sl.source,
        url:              sl.url,
        building_guess:   sl.building_guess,
        bedrooms_guess:   sl.bedrooms_guess,
        bathrooms_guess:  sl.bathrooms_guess,
        size_sqft:        sl.size_sqft,
        price_aed:        sl.price_aed,
        rent_aed:         sl.rent_aed,
        title:            sl.title
      },
      snapshot: snapshot,
      r2r_box:  r2r,
      valuation: engine_outputs
    }

    @analysis = Analysis.create!(
      scraped_listing:   sl,
      mode:              mode,
      inputs_json:       { scenario: scen, **inputs, pf_building: pf_building, pf_unit_type: unit_type_str },
      outputs_json:      outputs,
      credibility_score: cred,
      traffic_light:     light
    )

    redirect_to analysis_path(@analysis)
  rescue ActiveRecord::RecordInvalid => e
    Rails.logger.error("[analyze_link] DB save failed: #{e.class}: #{e.message}")
    render plain: "Failed to save analysis: #{e.message}", status: :unprocessable_entity
  rescue => e
    Rails.logger.error("[analyze_link] #{e.class}: #{e.message}")
    render plain: "Unable to analyze link right now.", status: :internal_server_error
  end

  private

  # --- helpers to normalize inputs and ensure a unit type ---
  BUILDING_SYNONYMS = {
    /seven\s*palm/i => "Seven Palm Jumeirah",
    /palm\s*tower/i => "The Palm Tower"
  }.freeze

  def normalize_building(name)
    return if name.blank?
    BUILDING_SYNONYMS.each { |rx, canonical| return canonical if name =~ rx }
    name
  end

  def unit_type_label(unit_type, bedrooms)
    return unit_type.name  if unit_type.respond_to?(:name)  && unit_type.name.present?
    return unit_type.label if unit_type.respond_to?(:label) && unit_type.label.present?
    "#{bedrooms}BR"
  end

  def normalize_unit_type_str(s)
    return "" if s.blank?
    x = s.to_s.strip.downcase
    d = x[/\d+/]
    d ? "#{d}BR" : x.upcase
  end

  def lookup_snapshot(building:, unit_type:)
    return nil if building.blank? || unit_type.blank?
    u = normalize_unit_type_str(unit_type)
    b = building.to_s.strip.downcase

    base = UnitMetric.where(unit_type: u)
    rel  = base.where("LOWER(building) = ?", b)
    rel  = base.where("LOWER(building) LIKE ?", "%#{b}%") if rel.none?
    if rel.none?
      short = b.gsub(/\b(palm jumeirah|residences|residence|dubai|the)\b/, "").squeeze(" ").strip
      rel = base.where("LOWER(building) LIKE ?", "%#{short}%") if short.present?
    end
    return nil if rel.none?

    snap = rel.maximum(:snapshot_on)
    return nil unless snap

    scope    = rel.where(snapshot_on: snap)
    revenues = scope.pluck(:revenue_potential).compact.sort
    return nil if revenues.empty?

    {
      building:     scope.limit(1).pluck(:building).first,
      unit_type:    u,
      snapshot_on:  snap,
      p10:          percentile(revenues, 0.10),
      p25:          percentile(revenues, 0.25),
      p75:          percentile(revenues, 0.75),
      p90:          percentile(revenues, 0.90),
      mean:         (revenues.sum(0.0) / revenues.size).round(0),
      sample_size:  revenues.size,
      adr_avg:      scope.average(:adr).to_f.round(2),
      occ_avg:      scope.average(:occupancy_pct).to_f.round(1)
    }
  end

  def percentile(sorted_vals, p)
    return sorted_vals.first if sorted_vals.length <= 1
    idx   = p * (sorted_vals.length - 1)
    lower = sorted_vals[idx.floor]
    upper = sorted_vals[idx.ceil]
    frac  = idx - idx.floor
    (lower + (upper - lower) * frac).round(0)
  end

  def decide_light(engine_outputs:, r2r:)
    feasible = engine_outputs.is_a?(Hash) && engine_outputs[:feasible] == true
    return "green" if feasible
    return "green" if r2r[:noi].to_i > 0
    "red"
  end

  def find_building(name)
    return nil if name.blank?
    Building.where("LOWER(name) = ?", name.to_s.downcase).first ||
      Building.where("name ILIKE ?", "%#{name}%").first
  end

  def find_unit_type_for_bedrooms(bedrooms)
    UnitType.where(bedrooms: bedrooms).first ||
      UnitType.where("LOWER(name) = ?", "#{bedrooms}br").first ||
      UnitType.where("LOWER(name) = ?", "#{bedrooms} br").first
  end

  def find_metric(building, unit_type)
    return nil unless building && unit_type
    if BuildingMetric.column_names.include?("building_id")
      BuildingMetric.where(building_id: building.id, unit_type_id: unit_type.id).first
    else
      BuildingMetric.where(building: building, unit_type: unit_type).first
    end
  end

  def monthly_to_annual(val)
    n = number_or_nil(val)
    n ? (n * 12) : nil
  end

  def number_or_nil(v)
    s = v.to_s.gsub(/[,_\s]/, "")
    return nil if s.blank?
    Integer(s) rescue Float(s) rescue nil
  end

  def first_number(*vals)
    vals.find { |v| number_or_nil(v) }.to_i
  end

  def build_r2r_breakdown(gross_revenue_aed:, annual_rent_aed:)
    platform_fee  = 8_213
    ops_costs     = 13_960
    furniture     = 15_000
    annual_rent   = annual_rent_aed.to_i

    noi = gross_revenue_aed.to_i - (annual_rent + platform_fee + ops_costs + furniture)
    margin = if gross_revenue_aed.to_i.zero?
      0.0
    else
      (noi / gross_revenue_aed.to_f) * 100.0
    end

    {
      gross_revenue: gross_revenue_aed.to_i,
      annual_rent:   annual_rent,
      platform_fee:  platform_fee,
      ops_costs:     ops_costs,
      furniture:     furniture,
      noi:           noi,
      margin:        margin.round(1)
    }
  end

  def guess_source_from(url)
    host = URI.parse(url).host rescue ""
    return "pf"      if host&.include?("propertyfinder")
    return "bayut"   if host&.include?("bayut")
    return "dubizzle" if host&.include?("dubizzle")
    "unknown"
  end

  def label_for_bedrooms(beds)
    b = beds.to_i
    return "Studio" if b == 0
    return "#{b}BR" if b > 0 && b <= 6
    nil
  end
end
