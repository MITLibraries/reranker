# frozen_string_literal: true

require "test_helper"
require 'yaml'

class TestSimpleScorer < Minitest::Test
  def test_simple_scorer_initialization
    scorer = Reranker::SimpleScorer.new
    assert_instance_of Reranker::SimpleScorer, scorer
  end

  def test_simple_scorer_merges_two_lists
    scorer = Reranker::SimpleScorer.new
    list_a = [
      { content: "A1", score: 10 },
      { content: "A2", score: 20 }
    ]
    list_b = [
      { content: "B1", score: 15 },
      { content: "B2", score: 25 }
    ]

    result = scorer.score(list_a, list_b)

    assert_equal 4, result.size
    # Expected order based on score descending
    expected_order = ["B2", "A2", "B1", "A1"]
    actual_order = result.map { |item| item[:content] }
    assert_equal expected_order, actual_order
  end

  def test_simple_scorer_merges_realistic_lists
    scorer = Reranker::SimpleScorer.new
    list_a = YAML.load_file('test/fixtures/primo_results_1769104948.yml')
    list_b = YAML.load_file('test/fixtures/timdex_results_1769104935.yml')

    result = scorer.score(list_a, list_b)
    assert_equal 220, result.size
  end

  def test_simple_scorer_with_single_list
    scorer = Reranker::SimpleScorer.new
    list_a = [
      { content: "A1", score: 5 },
      { content: "A2", score: 15 },
      { content: "A3", score: 10 }
    ]

    result = scorer.score(list_a)

    assert_equal 3, result.size
    expected_order = ["A2", "A3", "A1"]
    actual_order = result.map { |item| item[:content] }
    assert_equal expected_order, actual_order
  end

  def test_simple_scorer_sorts_merged_realistic_lists
    scorer = Reranker::SimpleScorer.new
    list_a = YAML.load_file('test/fixtures/primo_results_1769104948.yml')
    list_b = YAML.load_file('test/fixtures/timdex_results_1769104935.yml')

    result = scorer.score(list_a, list_b)

    # Verify that the result is sorted in descending order by score
    scores = result.map { |item| item[:score].to_f }
    assert_equal scores.sort.reverse, scores
  end
end
