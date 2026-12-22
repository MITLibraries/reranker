# frozen_string_literal: true

require_relative "../scorer"
require_relative "../score_gap"

module Reranker
  # Delay the tail after a sharp score drop by up to five source ranks.
  class GapDemotionScorer < Scorer
    include ScoreGap

    MAX_DELAY = 5

    def score(list_a, list_b = nil, query: nil)
      ranked = [list_a, list_b || []].each_with_index.flat_map do |list, source|
        length, share = leading_gap(list)
        delay = MAX_DELAY * share
        list.each_with_index.map do |item, index|
          rank = index < length ? index : index + delay
          [rank, source, item.dup]
        end
      end

      ranked.sort_by { |rank, source, _| [rank, source] }.map(&:last)
    end
  end
end
