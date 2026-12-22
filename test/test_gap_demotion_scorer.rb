# frozen_string_literal: true

require "test_helper"

class TestGapDemotionScorer < Minitest::Test
  def rows(source, scores)
    scores.each_with_index.map { |score, i| { id: "#{source}#{i}", score: score }.freeze }.freeze
  end

  def merge(a, b = nil)
    Reranker::Reranker.new(Reranker::GapDemotionScorer.new).rerank(a, b).map { |r| r[:id] }
  end

  def test_delays_only_the_tail_and_returns_to_alternating
    a = rows("a", [10, 10, 0, 0])
    b = rows("b", [1] * 8)
    assert_equal %w[a0 b0 a1 b1 b2 b3 b4 b5 b6 a2 b7 a3], merge(a, b)
  end

  def test_penalties_depend_on_relative_gap_size
    # A drops 60% (delay 3), B drops 100% (delay 5).
    a = rows("a", [10, 4, 3, 2, 1, 0])
    b = rows("b", %w[10 0 0 0])
    expected = %w[a0 b0 a1 a2 a3 b1 a4 b2 a5 b3]
    assert_equal expected, merge(a, b)
    assert_equal expected, merge(rows("a", [107, 47, 37, 27, 17, 7]), b)
  end

  def test_no_qualifying_drop_uses_zipper_order
    assert_equal %w[a0 b0 a1 b1 a2 b2 a3 b3], merge(rows("a", [4, 3, 2, 1]), rows("b", [9, nil, 0, 0]))
    assert_empty merge([])
    assert_equal %w[a0 a1 a2 a3], merge(rows("a", [9, 0, 0, 0]))
    assert_equal %w[b0], merge([], rows("b", [1]))
  end
end
