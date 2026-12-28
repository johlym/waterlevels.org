# frozen_string_literal: true

module AlertRuleKinds
  V1 = %w[flood_category_change threshold digest].freeze
  PHASE_F = %w[rate_of_rise in_range quiet_station approaching_stage].freeze
  ALL = (V1 + PHASE_F).freeze

  UNSUBSCRIBE_LABELS = {
    "flood_category_change" => "flood category alerts",
    "threshold" => "threshold alerts",
    "digest" => "daily digest",
    "rate_of_rise" => "rate of rise alerts",
    "in_range" => "in-range alerts",
    "quiet_station" => "quiet station alerts",
    "approaching_stage" => "approaching stage alerts"
  }.freeze

  module_function

  def v1?(kind)
    V1.include?(kind.to_s)
  end

  def known?(kind)
    ALL.include?(kind.to_s)
  end

  def unsubscribe_label(kind)
    UNSUBSCRIBE_LABELS[kind.to_s]
  end
end
