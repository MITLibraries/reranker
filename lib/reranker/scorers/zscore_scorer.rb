# frozen_string_literal: true

require_relative "../scorer"
require 'enumerable-stats'

module Reranker
  # Standardizes scores within each source using the sample standard deviation.
  # Singletons and constant lists receive neutral scores.
  #
  # https://www.statology.org/z-score-normalization/
  class ZscoreScorer < Scorer
    # Merges incoming lists then sorts based on score.
    # @param list_a [Array<Hash>] The first list of items
    # @param list_b [Array<Hash>] The second list of items (optional)
    # @param query [String] Ignored
    # @return [Array<Hash>] All items from both lists in reranked order
    def score(list_a, list_b = nil, query: nil)
      items = normalize_individual_list(list_a)
      items.concat(normalize_individual_list(list_b)) if list_b

      # Break ties by original position within the combined input (A then B).
      items.sort_by.with_index { |item, index| [-item.fetch(:normalized_score), index] }
    end

    # (x – μ) / σ
    def normalize(score, mean, std)
      (score - mean) / std
    end

    def normalize_individual_list(list)
      scores = list.map { |item| item[:score].to_f }
      mean = scores.mean
      std = scores.standard_deviation

      list.map do |item|
        item = item.dup
        item[:normalized_score] = std.positive? ? normalize(item.fetch(:score, 0).to_f, mean, std) : 0.0
        item
      end
    end
  end
end
