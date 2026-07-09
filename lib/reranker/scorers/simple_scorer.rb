# frozen_string_literal: true

require_relative "../scorer"

module Reranker
  # A scorer that sorts items naively by their `:score` attribute.
  #
  # Inherits from the base {Scorer} class. As different APIs use different
  # score algorithms, this is primarily useful for testing or as a baseline.
  class SimpleScorer < Scorer
    # Merges incoming lists then sorts them by the `:score` key in descending order.
    # Items without a `:score` key are treated as having a score of 0.
    #
    # @param list_a [Array<Hash>] The first list of items.
    # @param list_b [Array<Hash>, nil] The second list of items (optional).
    # @param query [String, nil] Ignored by this scorer.
    #
    # @return [Array<Hash>] All items from both lists, sorted by score descending.
    #
    # @example Merging two lists and sorting by score
    #   # 1. Define consistent input data
    #   list_a = [{id: 'A1', score: 100}, {id: 'A2', score: 80}, {id: 'A3', score: 60}]
    #   list_b = [{id: 'B1', score: 90}, {id: 'B2', score: 70}]
    #
    #   # 2. Score the lists
    #   scorer = SimpleScorer.new
    #   result = scorer.score(list_a, list_b)
    #
    #   # 3. Check the result
    #   #=> [{id: 'A1', score: 100}, {id: 'B1', score: 90}, {id: 'A2', score: 80}, {id: 'B2', score: 70}, {id: 'A3', score: 60}]
    def score(list_a, list_b = nil, query: nil)
      all_items = list_a.map(&:dup)
      all_items.concat(list_b.map(&:dup)) if list_b
      all_items.sort_by { |item| -item.fetch(:score, 0).to_f }
    end
  end
end
