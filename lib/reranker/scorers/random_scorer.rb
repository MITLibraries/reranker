# frozen_string_literal: true

require_relative "../scorer"

module Reranker
  # A simple scorer that shuffles items from both lists randomly.
  #
  # Inherits from the base {Scorer} class. Useful for testing or as a baseline
  # to measure the effectiveness of other scorers.
  class RandomScorer < Scorer
    # Shuffles and returns all items from both lists.
    #
    # The order of the returned items is non-deterministic.
    #
    # @param list_a [Array<Hash>] The first list of items.
    # @param list_b [Array<Hash>, nil] The second list of items (optional).
    # @param query [String, nil] Ignored by this scorer.
    #
    # @return [Array<Hash>] All items from both lists in a random order.
    #
    # @example Merging two lists randomly
    #   # 1. Define consistent input data
    #   list_a = [{id: 'A1', score: 100}, {id: 'A2', score: 80}, {id: 'A3', score: 60}]
    #   list_b = [{id: 'B1', score: 90}, {id: 'B2', score: 70}]
    #
    #   # 2. Score the lists
    #   scorer = RandomScorer.new
    #   result = scorer.score(list_a, list_b)
    #
    #   # 3. Check the result
    #   result.count #=> 5
    #   # The order is random, but it will contain all 5 items.
    #   # e.g., [{id: 'B2', ...}, {id: 'A1', ...}, {id: 'A3', ...}, ...]
    def score(list_a, list_b = nil, query: nil)
      all_items = list_a.map(&:dup)
      all_items.concat(list_b.map(&:dup)) if list_b
      all_items.shuffle
    end
  end
end
