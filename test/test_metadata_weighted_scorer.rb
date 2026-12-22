# frozen_string_literal: true

require "test_helper"
require_relative "../evaluation/runner"

class TestMetadataWeightedScorer < Minitest::Test
  def setup
    @scorer = Reranker::MetadataWeightedScorer.new
    @article = { title: "River Studies", format: "Article", creators: [{ value: "Lee, Blake" }] }
    @book = { title: "River Studies: Field Methods", format: "Book", contributors: [{ value: "Lee, Blake" }] }
  end

  def test_shared_contributor_and_matching_main_title_reverse_the_weight
    a = [@article, { title: "Second" }].freeze
    b = [@book, *4.times.map { |i| { id: i } }].freeze
    result = @scorer.score(a, b, query: "River Studies")
    assert_equal [*b.take(4), a.first, b.last, a.last], result
    refute_same b.first, result.first
    assert_equal a.first, Reranker::TitleWeightedScorer.new.score(a, b, query: "River Studies").first
  end

  def test_query_contributor_can_disambiguate_an_article_by_another_author
    article = @article.merge(title: "River Studies by Lee", creators: ["Jones"])
    assert_equal @book, @scorer.score([article], [@book], query: "Lee river studies").first
    assert_equal article, @scorer.score([article], [@book], query: "Jones river studies").first
  end

  def test_review_and_isbn_with_json_keys
    book = { "title" => "River Studies", "identifiers" => [{ "kind" => "ISBN", "value" => "123" }] }
    review = { "format" => "Review", "title" => "River Studies" }
    assert_equal book, @scorer.score([review], [book], query: "river studies").first
    unspecified = book.merge("format" => "Not specified")
    assert_equal unspecified, @scorer.score([review], [unspecified], query: "river studies").first
    assert_equal review, @scorer.score([review], [book.merge("format" => "Chapter")], query: "river studies").first
  end

  def test_preserves_title_weighting_without_supporting_evidence
    [nil, "River", "River Studies review", "River Studies"].each do |query|
      a = [@article.merge(creators: [])]
      b = [@book]
      assert_equal Reranker::TitleWeightedScorer.new.score(a, b, query: query), @scorer.score(a, b, query: query)
    end
    assert_equal [@book], @scorer.score([], [@book])
    assert_equal [@book], @scorer.score([@book])
    assert_empty @scorer.score([])
  end

  def test_evaluator_accepts_string_creators_and_either_list_order
    book = @book.merge(id: "b", contributors: [], creators: ["Blake Lee"])
    article = @article.merge(id: "a")
    runner = Evaluation::Runner.allocate
    assert_equal [book, article], runner.rank("metadata_weighted", [[book], [article]], "River Studies")
  end
end
