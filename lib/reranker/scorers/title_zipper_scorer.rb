# frozen_string_literal: true

require_relative "zipper_merge_scorer"
require_relative "../title_preference"

module Reranker
  # Alternate sources starting with the stronger first-title match.
  class TitleZipperScorer < ZipperMergeScorer
    include TitlePreference

    def score(list_a, list_b = nil, query: nil)
      first, second = preferred_lists(list_a, list_b || [], query)
      super(first, second, query: query)
    end
  end
end
