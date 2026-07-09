# frozen_string_literal: true

require_relative "../scorer"
require 'enumerable-stats'

module Reranker
  # A scorer that sorts items after normalization of every score in a results such that the mean of all of the values
  # is 0 and the standard deviation is 1.
  #
  # https://www.statology.org/z-score-normalization/
  class ZscoreScorer < Scorer
    # Merges incoming lists then sorts based on score.
    # @param list_a [Array<Hash>] The first list of items
    # @param list_b [Array<Hash>] The second list of items (optional)
    # @param query [String] Ignored
    # @return [Array<Hash>] All items from both lists in reranked order
    def score(list_a, list_b = nil, query: nil)
      # First we normalize each list individually
      normalized_list_a = normalize_individual_list(list_a)
      normalized_list_b = normalize_individual_list(list_b) if list_b

      # Then we combine the lists
      all_items = normalized_list_a.map(&:dup)
      all_items.concat(normalized_list_b.map(&:dup)) if list_b

      # Then we normalize the scores in the merged list
      # normalized_scores = all_items.map{|x| x[:normalized_score].to_f || 0}
      # mean = normalized_scores.mean
      # std = normalized_scores.standard_deviation
      scores = all_items.map{|x| x[:normalized_score].to_f || 0}
      renormalized_list = normalize_merged_list(all_items, scores)

      # Finally we sort by the normalized score
      renormalized_list.sort_by { |item| -item.fetch(:renormalized_score, 0).to_f }
    end

    # (x – μ) / σ
    def normalize(score, mean, std)
      (score - mean) / std
    end

    def normalize_merged_list(list, scores)
      mean = scores.mean
      std = scores.standard_deviation

      list.each do |item|
        item[:renormalized_score] = std.positive? ? normalize(item.fetch(:normalized_score, 0).to_f, mean, std) : 0.0
      end

      list
    end

    def normalize_individual_list(list)
      scores = list.map{|x| x[:score].to_f || 0}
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
