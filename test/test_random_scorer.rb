# frozen_string_literal: true

require "test_helper"

class TestRandomScorer < Minitest::Test
  def test_reranker_initialization
    scorer = Reranker::RandomScorer.new
    reranker = Reranker::Reranker.new(scorer)
    assert_instance_of Reranker::Reranker, reranker
  end

  def test_rerank_single_list
    scorer = Reranker::RandomScorer.new
    reranker = Reranker::Reranker.new(scorer)
    items = [
      { content: "First item" },
      { content: "Second item" },
      { content: "Third item" }
    ]

    result = reranker.rerank(items)

    assert_equal 3, result.size
    assert result.map { |item| item[:content] }.sort == items.map { |item| item[:content] }.sort
  end

  def test_rerank_two_lists
    scorer = Reranker::RandomScorer.new
    reranker = Reranker::Reranker.new(scorer)
    list_a = [
      { content: "A1" },
      { content: "A2" }
    ]
    list_b = [
      { content: "B1" },
      { content: "B2" }
    ]

    result = reranker.rerank(list_a, list_b)

    assert_equal 4, result.size
    contents = result.map { |item| item[:content] }
    assert contents.include?("A1")
    assert contents.include?("A2")
    assert contents.include?("B1")
    assert contents.include?("B2")
  end

  def test_rerank_with_query
    scorer = Reranker::RandomScorer.new
    reranker = Reranker::Reranker.new(scorer)
    items = [{ content: "test" }]

    result = reranker.rerank(items, query: "search term")

    assert_equal 1, result.size
  end

  def test_rerank_preserves_metadata
    scorer = Reranker::RandomScorer.new
    reranker = Reranker::Reranker.new(scorer)
    items = [
      { content: "Item 1", score: 0.9, category: "A" },
      { content: "Item 2", custom: "data" }
    ]

    result = reranker.rerank(items)

    assert_equal 2, result.size
    item_1 = result.find { |i| i[:content] == "Item 1" }
    assert_equal 0.9, item_1[:score]
    assert_equal "A", item_1[:category]

    item_2 = result.find { |i| i[:content] == "Item 2" }
    assert_equal "data", item_2[:custom]
  end

  def test_rerank_validation
    scorer = Reranker::RandomScorer.new
    reranker = Reranker::Reranker.new(scorer)

    assert_raises(Reranker::Error) { reranker.rerank("not an array") }
    assert_raises(Reranker::Error) { reranker.rerank([], "not an array") }
  end

  def test_random_scorer
    scorer = Reranker::RandomScorer.new
    items = [
      { content: "first" },
      { content: "second" }
    ]

    result = scorer.score(items)

    assert_equal 2, result.size
  end
end
