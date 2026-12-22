# frozen_string_literal: true

require "test_helper"
require 'yaml'

class TestZscoreScorer < Minitest::Test
  def test_zscore_scorer_initialization
    scorer = Reranker::ZscoreScorer.new
    assert_instance_of Reranker::ZscoreScorer, scorer
  end

  def test_zscore_scorer_merges_realistic_lists
    scorer = Reranker::ZscoreScorer.new
    list_a = YAML.load_file('test/fixtures/primo_results_1769104948.yml')
    list_b = YAML.load_file('test/fixtures/timdex_results_1769104935.yml')

    result = scorer.score(list_a, list_b)

    assert_equal 220, result.size
    tied = ->(item) { item[:score].to_f == 13.634939 }
    smaller = scorer.score(list_a.first(20), list_b)
    expected_ids = list_b.select(&tied).map { |item| item[:identifier] }
    assert_equal 6, expected_ids.size
    assert_equal expected_ids, smaller.select(&tied).map { |item| item[:identifier] }
  end

  def test_sorts_by_each_lists_sample_z_scores
    list_a = [{ score: "2" }, { score: "3" }, { score: "1" }]
    list_b = [{ score: 100 }, { score: 200 }]

    result = Reranker::ZscoreScorer.new.score(list_a, list_b)

    assert_equal ["3", 200, "2", 100, "1"], result.map { |item| item[:score] }
    expected = [1, Math.sqrt(0.5), 0, -Math.sqrt(0.5), -1]
    result.zip(expected).each do |item, z_score|
      assert_in_delta z_score, item.fetch(:normalized_score), 1e-12
      refute item.key?(:renormalized_score)
    end
  end

  def test_equal_z_scores_keep_combined_input_order
    list_a = [2, 3, 1, 3].each_with_index.map { |score, i| { id: "a#{i}", score: score } }
    list_b = [16, 24, 8, 24].each_with_index.map { |score, i| { id: "b#{i}", score: score } }

    result = Reranker::ZscoreScorer.new.score(list_a, list_b)

    assert_equal %w[a1 a3 b1 b3 a0 b0 a2 b2], result.map { |item| item[:id] }
  end

  def test_singleton_and_constant_scores_are_neutral
    result = Reranker::ZscoreScorer.new.score([{ score: 999 }], [{ score: 1 }, { score: 1 }])

    assert_equal [999, 1, 1], result.map { |item| item[:score] }
    assert_equal [0.0, 0.0, 0.0], result.map { |item| item.fetch(:normalized_score) }
  end

  def test_zscore_scorer_does_not_mutate_inputs
    scorer = Reranker::ZscoreScorer.new
    list_a = [{ content: "A1", score: 1 }, { content: "A2", score: 2 }]
    list_b = [{ content: "B1", score: 10 }, { content: "B2", score: 20 }]

    scorer.score(list_a, list_b)

    refute list_a.any? { |item| item.key?(:normalized_score) || item.key?(:renormalized_score) }
    refute list_b.any? { |item| item.key?(:normalized_score) || item.key?(:renormalized_score) }
  end
end
