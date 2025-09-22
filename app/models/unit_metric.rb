# frozen_string_literal: true
class UnitMetric < ApplicationRecord
  validates :building, :unit_type, :snapshot_on, presence: true
end
