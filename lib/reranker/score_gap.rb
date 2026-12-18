# frozen_string_literal: true

module Reranker
  # Returns the number of records before a qualifying drop and its share of the score range.
  module ScoreGap
    MAX_PREFIX = 5
    MIN_RANGE_SHARE = 0.25
    MIN_MEAN_MULTIPLE = 3

    private

    def leading_gap(list)
      return [0, 0.0] if list.size <= MIN_MEAN_MULTIPLE

      scores = list.map { |item| Float(item[:score], exception: false) }
      return [0, 0.0] unless scores.all? { |score| score&.finite? }

      # An increase is not a drop. Backend order can differ from score order.
      drops = scores.each_cons(2).map { |a, b| [a - b, 0.0].max }
      largest = drops.max
      return [0, 0.0] unless largest.positive?
      return [0, 0.0] if largest < (scores.max - scores.min) * MIN_RANGE_SHARE
      return [0, 0.0] if largest < MIN_MEAN_MULTIPLE * (drops.sum / drops.size)

      length = drops.index(largest) + 1
      return [0, 0.0] if length > MAX_PREFIX

      [length, largest / (scores.max - scores.min)]
    end
  end
end
