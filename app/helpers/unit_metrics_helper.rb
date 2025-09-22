# app/helpers/unit_metrics_helper.rb
module UnitMetricsHelper
  def fmt_aed(amount)
    return "-" if amount.nil?
    number_to_currency(amount, unit: "AED ", precision: 0)
  end

  def fmt_pct(val)
    return "-" if val.nil?
    "#{val.to_f.round(1)}%"
  end

  def fmt_dec(val, precision: 2)
    return "-" if val.nil?
    number_with_precision(val, precision: precision)
  end
end
