# frozen_string_literal: true

require_relative "../scorer"

module Reranker
  # A scorer that performs a "zipper merge" on two lists of items.
  #
  # Inherits from the base {Scorer} class. It alternates taking items
  # from `list_a` and `list_b`: A[0], B[0], A[1], B[1], etc. When one list
  # is exhausted, the remaining items from the other list are appended.
  class ZipperMergeScorer < Scorer
    # Merges two lists by interleaving their items.
    #
    # @param list_a [Array<Hash>] The first list of items.
    # @param list_b [Array<Hash>, nil] The second list of items (optional).
    # @param query [String, nil] Ignored by this scorer.
    #
    # @return [Array<Hash>] A new list with items interleaved in a zipper pattern.
    #
    # @example Interleaving two lists
    #   # 1. Define consistent input data
    #   list_a = [{id: 'A1', score: 100}, {id: 'A2', score: 80}, {id: 'A3', score: 60}]
    #   list_b = [{id: 'B1', score: 90}, {id: 'B2', score: 70}]
    #
    #   # 2. Score the lists
    #   scorer = ZipperMergeScorer.new
    #   result = scorer.score(list_a, list_b)
    #
    #   # 3. Check the result
    #   #=> [{id: 'A1', ...}, {id: 'B1', ...}, {id: 'A2', ...}, {id: 'B2', ...}, {id: 'A3', ...}]
    def score(list_a, list_b = nil, query: nil)
      list_b ||= []
      merged = []
      index = 0

      # Alternate items from both lists
      while index < list_a.length || index < list_b.length
        merged << list_a[index].dup if index < list_a.length
        merged << list_b[index].dup if index < list_b.length
        index += 1
      end

      merged
    end
  end
end
