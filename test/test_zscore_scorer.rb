# frozen_string_literal: true

require "test_helper"
require 'yaml'
require 'debug'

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
end
