# frozen_string_literal: true

module Reranker
  # Base class for scorers that merge and rerank two lists of items.
  # Subclasses must implement the `score` method.
  class Scorer
    # Merges and reranks two lists of items.
    # @param list_a [Array<Hash>] The first list of items
    # @param list_b [Array<Hash>] The second list of items (optional)
    # @param query [String] Optional query string for scoring context
    # @return [Array<Hash>] The merged and reranked array of items
    def score(list_a, list_b = nil, query: nil)
      raise NotImplementedError, "Subclasses must implement the score method"
    end
  end
end
