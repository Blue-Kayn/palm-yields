# frozen_string_literal: true
class ValuationEngine
  DEFAULTS = {
    platform_fee_pct:    0.03,
    ops_costs_aed:       13_960,
    furniture_aed_year:  15_000
  }.freeze

  def self.call(mode:, building_metric:, inputs:, scenario: :base)
    scenario = scenario.to_s
    potential = building_metric&.revenue_for(scenario).to_i
    band      = building_metric&.revenue_band

    platform = (potential * DEFAULTS[:platform_fee_pct]).round
    ops      = DEFAULTS[:ops_costs_aed]

    case mode.to_s
    when "r2r"
      annual_rent = inputs[:annual_rent_aed].to_i
      noi         = potential - annual_rent - ops - DEFAULTS[:furniture_aed_year]
      margin_pct  = potential.positive? ? (noi.to_f / potential) : nil
      feasible    = potential.positive? && noi > 60_000 && margin_pct && margin_pct >= 0.25

      {
        mode: mode, scenario: scenario,
        gross_revenue: potential, revenue_band: band,
        platform_fee: platform, ops_costs: ops, furniture: DEFAULTS[:furniture_aed_year],
        base_rent: annual_rent, noi: noi, margin_pct: margin_pct, feasible: feasible
      }

    when "buy"
      price      = inputs[:price_aed].to_i
      svc_charge = inputs[:service_charge_aed_year].to_i
      noi        = potential - platform - ops - svc_charge
      yield_pct  = price.positive? ? (noi.to_f / price) : nil

      {
        mode: mode, scenario: scenario,
        gross_revenue: potential, revenue_band: band,
        platform_fee: platform, ops_costs: ops, service_charge: svc_charge,
        noi: noi, yield_pct: yield_pct
      }

    when "management"
      mgmt_pct   = inputs[:mgmt_fee_pct].to_f / 100.0
      mgmt_fee   = (potential * mgmt_pct).round
      owner_noi  = potential - mgmt_fee - platform - ops

      {
        mode: mode, scenario: scenario,
        gross_revenue: potential, revenue_band: band,
        platform_fee: platform, ops_costs: ops,
        mgmt_fee_pct: mgmt_pct, mgmt_fee: mgmt_fee,
        owner_noi: owner_noi
      }
    else
      { mode: mode, scenario: scenario, gross_revenue: potential, revenue_band: band }
    end
  end
end
