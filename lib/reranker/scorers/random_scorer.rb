# frozen_string_literal: true

require_relative "../scorer"

module Reranker
  # A simple scorer that shuffles items from both lists randomly.
  # Useful for testing or as a baseline.
  class RandomScorer < Scorer
    # Shuffles and returns all items from both lists.
    # @param list_a [Array<Hash>] The first list of items
    # @param list_b [Array<Hash>] The second list of items (optional)
    # @param query [String] Ignored
    # @return [Array<Hash>] All items from both lists in random order
    def score(list_a, list_b = nil, query: nil)
      all_items = list_a.map(&:dup)
      all_items.concat(list_b.map(&:dup)) if list_b
      all_items.shuffle
    end
  end
end
