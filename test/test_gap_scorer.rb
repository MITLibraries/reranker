# frozen_string_literal: true

require "test_helper"

class TestGapScorer < Minitest::Test
  def rows(source, scores)
    scores.each_with_index.map { |score, i| { id: "#{source}#{i}", score: score }.freeze }.freeze
  end

  def merge(a, b = nil)
    Reranker::Reranker.new(Reranker::GapScorer.new).rerank(a, b).map { |r| r[:id] }
  end

  def test_promotes_second_source_without_reversing_the_tail
    a = rows("a", [5, 4, 3, 2, 1])
    b = rows("b", %w[10 9 1 1 1])
    expected = %w[b0 b1 a0 a1 a2 b2 a3 b3 a4 b4]
    assert_equal expected, merge(a, b)
    assert_equal expected, merge(a, rows("b", [1007, 907, 107, 107, 107]))
  end

  def test_both_prefixes_and_unequal_lengths
    a = rows("a", [10, 10, 10, 1, 1])
    b = rows("b", [8, 0, 0, 0])
    assert_equal %w[a0 b0 a1 a2 b1 b2 a3 b3 a4], merge(a, b)
  end

  def test_weak_late_missing_or_unusable_gaps_keep_zipper_order
    a = rows("a", [1, 1, 1])
    [[9, 8, 7, 6], [9, 0], [1, 1, 1, 1], [5, 5, 5, 5, 5, 5, 1],
     [9, nil, 0, 0], [9, "bad", 0, 0], [9, Float::INFINITY, 0, 0],
     [9, 8, 7, 6, 5, 4, 3, 2, 1] + [1] * 20].each do |scores|
      b = rows("b", scores)
      assert_equal Reranker::ZipperMergeScorer.new.score(a, b).map { |r| r[:id] }, merge(a, b)
    end
  end

  def test_empty_or_single_source
    assert_empty merge([])
    assert_equal %w[a0 a1], merge(rows("a", [2, 1]))
    assert_equal %w[b0], merge([], rows("b", [1]))
  end
end
