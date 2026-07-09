# frozen_string_literal: true

require "test_helper"

class TestZipperMergeScorer < Minitest::Test
  def test_zipper_merge_scorer_initialization
    scorer = Reranker::ZipperMergeScorer.new
    assert_instance_of Reranker::ZipperMergeScorer, scorer
  end

  def test_zipper_merge_basic
    scorer = Reranker::ZipperMergeScorer.new
    list_a = [
      { content: "A1" },
      { content: "A2" }
    ]
    list_b = [
      { content: "B1" },
      { content: "B2" }
    ]

    result = scorer.score(list_a, list_b)

    assert_equal 4, result.size
    assert_equal "A1", result[0][:content]
    assert_equal "B1", result[1][:content]
    assert_equal "A2", result[2][:content]
    assert_equal "B2", result[3][:content]
  end

  def test_zipper_merge_with_reranker
    list_a = [
      { content: "A1" },
      { content: "A2" },
      { content: "A3" }
    ]
    list_b = [
      { content: "B1" },
      { content: "B2" }
    ]

    scorer = Reranker::ZipperMergeScorer.new
    reranker = Reranker::Reranker.new(scorer)

    result = reranker.rerank(list_a, list_b)

    assert_equal 5, result.size
    assert_equal "A1", result[0][:content]
    assert_equal "B1", result[1][:content]
    assert_equal "A2", result[2][:content]
    assert_equal "B2", result[3][:content]
    assert_equal "A3", result[4][:content]
  end

  def test_zipper_merge_unequal_lists
    list_a = [
      { content: "A1" },
      { content: "A2" },
      { content: "A3" }
    ]
    list_b = [
      { content: "B1" }
    ]

    scorer = Reranker::ZipperMergeScorer.new
    result = scorer.score(list_a, list_b)

    assert_equal 4, result.size
    assert_equal "A1", result[0][:content]
    assert_equal "B1", result[1][:content]
    assert_equal "A2", result[2][:content]
    assert_equal "A3", result[3][:content]
  end

  def test_zipper_merge_single_list
    list_a = [
      { content: "A1" },
      { content: "A2" }
    ]

    scorer = Reranker::ZipperMergeScorer.new
    result = scorer.score(list_a)

    assert_equal 2, result.size
    assert_equal "A1", result[0][:content]
    assert_equal "A2", result[1][:content]
  end

  def test_zipper_merge_preserves_metadata
    list_a = [
      { content: "A1", score: 0.9, category: "search" }
    ]
    list_b = [
      { content: "B1", custom: "field" }
    ]

    scorer = Reranker::ZipperMergeScorer.new
    result = scorer.score(list_a, list_b)

    assert_equal 0.9, result[0][:score]
    assert_equal "search", result[0][:category]
    assert_equal "field", result[1][:custom]
  end

  def test_zipper_merge_empty_lists
    scorer = Reranker::ZipperMergeScorer.new

    result = scorer.score([], [])

    assert_equal 0, result.size
  end

  def test_zipper_merge_empty_list_a
    list_b = [{ content: "B1" }]

    scorer = Reranker::ZipperMergeScorer.new
    result = scorer.score([], list_b)

    assert_equal 1, result.size
    assert_equal "B1", result[0][:content]
  end
end
