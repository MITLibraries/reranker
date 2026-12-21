# frozen_string_literal: true

require_relative "../scorer"
require_relative "../title_preference"

module Reranker
  # Take four records from the stronger first-title match, then one from the other source.
  class TitleWeightedScorer < Scorer
    include TitlePreference

    def score(list_a, list_b = nil, query: nil)
      first, second = preferred_lists(list_a, list_b || [], query)
      remaining = second.dup
      merged = []
      first.each_slice(4) do |block|
        merged.concat(block)
        merged << remaining.shift unless remaining.empty?
      end
      merged.concat(remaining).map!(&:dup)
    end
  end
end
