# frozen_string_literal: true

require_relative "../scorer"
require_relative "../score_gap"

module Reranker
  # Move the leading group above a pronounced score drop to the front.
  # Both groups retain their relative positions in the original zipper.
  class GapScorer < Scorer
    include ScoreGap

    def score(list_a, list_b = nil, query: nil)
      lists = [list_a, list_b || []]
      lengths = lists.map { |list| leading_gap(list).first }
      front = []
      rest = []

      lists.map(&:size).max.times do |rank|
        lists.each_with_index do |list, source|
          next if rank >= list.size

          group = rank < lengths[source] ? front : rest
          group << list[rank].dup
        end
      end
      front + rest
    end
  end
end
