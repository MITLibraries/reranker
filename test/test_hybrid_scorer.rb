# frozen_string_literal: true

require "test_helper"

class TestHybridScorer < Minitest::Test
  def rows(source, scores)
    scores.each_with_index.map { |score, i| { id: "#{source}#{i}", score: score }.freeze }.freeze
  end

  def merge(a, b = nil)
    Reranker::Reranker.new(Reranker::HybridScorer.new).rerank(a, b).map { |r| r[:id] }
  end

  def test_ordinary_scores_follow_zipper_even_with_different_scales
    assert_equal %w[a0 b0 a1 b1 a2], merge(rows("a", [3, 2, 1]), rows("b", [200, 100]))
  end

  def test_second_source_can_lead_and_alternation_resumes_with_first_source
    a = rows("a", [1, 1, 1])
    b = rows("b", ["9", "8"] + [0] * 18)
    assert_equal %w[b0 b1 a0 b2 a1 b3 a2], merge(a, b).take(7)
  end

  def test_caps_the_initial_run_and_preserves_every_record_in_source_order
    a = rows("a", [9] * 4 + [0] * 26)
    b = rows("b", [1, 1])
    ids = merge(a, b)
    assert_equal %w[a0 a1 a2 b0 a3 b1], ids.take(6)
    assert_equal a.map { |r| r[:id] }, ids.grep(/^a/)
    assert_equal %w[b0 b1], ids.grep(/^b/)
  end

  def test_competing_heads_and_ties
    a = rows("a", [1] + [0] * 9)
    b = rows("b", [1] + [0] * 19)
    assert_equal %w[b0 a0 b1 a1], merge(a, b).take(4)
    assert_equal %w[a0 b0 a1 b1], merge(a, rows("b", [1] + [0] * 9)).take(4)
  end

  def test_does_not_pull_a_later_outlier_ahead_of_its_peers
    b = rows("b", [0, 10] + [0] * 10)
    assert_equal %w[a0 b0 a1 b1], merge(rows("a", [nil, nil]), b).take(4)
  end

  def test_empty_and_singleton_inputs
    assert_empty merge([], [])
    assert_equal %w[b0], merge([], rows("b", [999]))
    assert_equal %w[a0 a1], merge(rows("a", [nil, 1]))
  end
end
