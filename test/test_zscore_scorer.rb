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
