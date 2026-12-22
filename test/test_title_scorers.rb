# frozen_string_literal: true

require "test_helper"

class TestTitleScorers < Minitest::Test
  def setup
    @zipper = Reranker::TitleZipperScorer.new
    @weighted = Reranker::TitleWeightedScorer.new
    @a = records("a", "Heat pump handbook", 9)
    @b = records("b", "Heat pump", 6)
  end

  def test_selects_once_and_preserves_order_in_both_directions
    assert_equal %w[b1 a1 b2 a2 b3 a3 b4 a4 b5 a5 b6 a6 a7 a8 a9], ids(@zipper, "heat pump")
    assert_equal %w[b1 b2 b3 b4 a1 b5 b6 a2 a3 a4 a5 a6 a7 a8 a9], ids(@weighted, "heat pump")
    assert_equal %w[a1 b1 a2 b2 a3 b3 a4 b4 a5 b5 a6 b6 a7 a8 a9], ids(@zipper, "handbook")
    assert_equal %w[a1 a2 a3 a4 b1 a5 a6 a7 a8 b2 a9 b3 b4 b5 b6], ids(@weighted, "handbook")
  end

  def test_shorter_title_can_win_despite_fewer_matching_words
    assert_leads_b("red blue green", "red blue green black white purple", "red blue")
  end

  def test_normalizes_unicode_case_punctuation_and_repeated_words
    assert_leads_b("ＳＴＲＡＳＳＥ pump", "pump", "Pump_pump—Straße")
  end

  def test_retains_combining_marks_when_comparing_titles
    assert_leads_b("कला", "कल", "कला")
  end

  def test_catalog_breaks_only_perfect_word_set_ties
    assert_leads_b("heat pump", "Heat pump", "pump: HEAT", identifier: "alma:123")
    assert_leads_b("heat pump", "Heat pump", "pump: HEAT", id: "timdex:alma:123")
    assert_leads_a("heat pump", "heat pump", "heat pump", identifier: "cdi_123")
    assert_leads_a("heat pump", "heat", "pump", identifier: "alma:123")
    assert_leads_a("heat pump", "heat pump", "heat", identifier: "alma:123")
    assert_leads_a("heat pump", "heat pump", "heat pump", id: "timdex:alma:invalid")
  end

  def test_missing_text_and_empty_lists
    assert_leads_b("pump", nil, "pump")
    assert_leads_a(nil, nil, "pump", identifier: "alma:123")
    assert_leads_a("!!!", nil, nil, identifier: "alma:123")
    [@zipper, @weighted].each do |scorer|
      assert_empty scorer.score([])
      assert_equal @a, scorer.score(@a)
      assert_equal @b, scorer.score([], @b, query: "pump")
      assert_equal @a, scorer.score(@a, [], query: "pump")
    end
  end

  def test_json_keys_and_frozen_inputs
    a = [{ "title" => "Heat pump", "score" => 100 }.freeze].freeze
    b = [{ "title" => "Heat pump", "identifier" => "alma:123", "score" => 1 }.freeze].freeze
    [@zipper, @weighted].each do |scorer|
      results = Reranker::Reranker.new(scorer).rerank(a, b, query: "heat pump")
      assert_equal [b.first, a.first], results
      refute_same b.first, results.first
      refute_same a.first, results.last
    end
  end

  private

  def records(prefix, title, size)
    Array.new(size) { |i| { id: "#{prefix}#{i + 1}", title: i.zero? ? title : "handbook" } }
  end

  def ids(scorer, query)
    scorer.score(@a, @b, query: query).map { |record| record[:id] }
  end

  def assert_leads_b(query, a, b, **fields)
    assert_leader(:b, query, a, b, fields)
  end

  def assert_leads_a(query, a, b, **fields)
    assert_leader(:a, query, a, b, fields)
  end

  def assert_leader(expected, query, a, b, fields)
    [@zipper, @weighted].each do |scorer|
      results = scorer.score([{ title: a, source: :a }], [fields.merge(title: b, source: :b)], query: query)
      assert_equal expected, results.first[:source]
    end
  end
end
