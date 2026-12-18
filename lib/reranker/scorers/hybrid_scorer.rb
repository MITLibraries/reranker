# frozen_string_literal: true

require_relative "zscore_scorer"
require_relative "zipper_merge_scorer"

module Reranker
  # Promote a short run of exceptional leading matches, then alternate.
  # Compare only the heads of the lists so neither backend loses its ordering.
  class HybridScorer < Scorer
    MIN_Z = 2.0
    MAX_PER_SOURCE = 3

    def score(list_a, list_b = nil, query: nil)
      normalizer = ZscoreScorer.new
      lists = [list_a, list_b || []].map { |list| normalizer.normalize_individual_list(list) }
      promoted = []
      counts = [0, 0]
      next_source = 0

      loop do
        eligible = [0, 1].select do |i|
          head = lists[i].first
          head && counts[i] < MAX_PER_SOURCE && head.fetch(:normalized_score) >= MIN_Z
        end
        break if eligible.empty?

        # max_by keeps A first when both heads have the same z-score.
        source = eligible.max_by { |i| lists[i].first.fetch(:normalized_score) }
        promoted << lists[source].shift
        counts[source] += 1
        next_source = 1 - source
      end

      promoted + ZipperMergeScorer.new.score(lists[next_source], lists[1 - next_source])
    end
  end
end
