# frozen_string_literal: true

require "test_helper"
require_relative "../evaluation/report"

class TestEvaluation < Minitest::Test
  def setup
    @snapshot, @judgments = Evaluation::Synthetic.build
    @runner = Evaluation::Runner.new(@snapshot, @judgments)
  end

  def test_title_scorers_use_qualified_catalog_ids
    primo = [{ id: "primo:cdi_123", title: "Inventing Temperature" }]
    timdex = (1..5).map { |n| { id: "timdex:alma:#{n}", title: "Inventing Temperature" } }
    lists = [primo, timdex]

    zipper = @runner.rank("title_zipper", lists, "inventing temperature")
    weighted = @runner.rank("title_weighted", lists, "inventing temperature")
    assert_equal [timdex.first, primo.first, *timdex.drop(1)], zipper
    assert_equal [*timdex.take(4), primo.first, timdex.last], weighted
  end

  def test_design_example
    pool = %w[p1 p2 t1].map { |id| { id: id } }
    merged = pool.values_at(0, 2, 1)
    labels = { p1: { grade: 3 }, p2: { grade: 2 }, t1: { grade: 0 } }
    assert_in_delta 0.955830589, Evaluation::Metrics.score({ kind: "topical" }, pool, merged, labels)[:ndcg10], 1e-8
    assert_equal 1.0, Evaluation::Metrics.score({ kind: "topical" }, pool, pool, labels)[:ndcg10]
    search = { kind: "known", targets: ["p2"] }
    assert_equal({ rr: 1.0 / 3, hit5: 1.0 }, Evaluation::Metrics.score(search, pool, merged, {}))
    assert_equal({ rr: 0.5, hit5: 1.0 }, Evaluation::Metrics.score(search, pool, pool, {}))
  end

  def test_discounts_and_cutoffs
    pool = 21.times.map { |i| { id: i.to_s } }
    labels = pool.to_h { |r| [r[:id].to_sym, { grade: 0 }] }
    labels[:"10"][:grade] = 3
    scores = Evaluation::Metrics.score({ kind: "topical" }, pool, pool, labels)
    assert_equal 0, scores[:ndcg5]
    assert_equal 0, scores[:ndcg10]
    assert_in_delta 1 / Math.log2(12), scores[:ndcg20]
  end

  def test_reproducible_runs_and_exclusions
    rows = @runner.run
    assert_equal rows, @runner.run
    assert_equal Evaluation::Synthetic.build, [@snapshot, @judgments]
    excluded = rows.select { |row| row[:reason] }
    assert_equal %w[missing zero empty miss failed], excluded.map { |row| row[:search][:id] }
    assert_equal ["incomplete judgments", "zero gain", "empty pool", "retrieval miss", "capture failed"],
                 excluded.map { |row| row[:reason] }
    atlas = rows.find { |row| row[:search][:id] == "atlas" }
    assert_equal [1, 0], atlas[:runs].map { |run| run[:scores][:hit5] }
    assert_in_delta (1.0 / 7) - 0.5, atlas[:delta]
  end

  def test_diagnostics_without_labels
    @judgments[:labels].clear
    depth = @runner.run.find { |row| row[:search][:id] == "depth" }
    assert_equal "incomplete judgments", depth[:reason]
    zipper, zscore = depth[:runs].map { |run| run[:diagnostics][:probes] }
    assert_equal 0, zipper.assoc("100/100").last
    assert_operator zscore.assoc("100/100").last, :>, 0
    assert_equal [10, 10, 0], zscore.assoc("Primo ×100").last(3)
  end

  def test_scaling_probe_preserves_missing_scores_for_gap_scorer
    primo = [9, 8, nil, 0, 0].each_with_index.map do |score, i|
      { id: "p#{i}", score: score, source: :primo, rank: i + 1 }
    end
    timdex = [{ id: "t0", score: 1, source: :timdex, rank: 1 }]
    lists = [primo, timdex]
    ranked = @runner.rank("gap", lists, "test")
    probes = @runner.send(:diagnostics, "gap", lists, lists, "test", ranked)[:probes]

    assert_equal 0, probes.assoc("Primo ×100").last
  end

  def test_snapshot_mismatch_and_duplicate_records
    assert_raises(ArgumentError) { Evaluation::Runner.new(@snapshot, @judgments.merge(snapshot: "wrong")) }
    records = @snapshot[:cases].first[:primo]
    records << records.first
    assert_raises(ArgumentError) { @runner.run }
  end

  def test_json_round_trip_and_html_escaping
    snapshot, judgments = JSON.parse(JSON.generate([@snapshot, @judgments]), symbolize_names: true)
    assert_equal @runner.run, Evaluation::Runner.new(snapshot, judgments).run
    snapshot[:cases].first[:primo].first[:title] = "<script>alert(1)</script>"
    report = Evaluation::Report.new(Evaluation::Runner.new(snapshot, judgments).run, %w[zipper zscore], "sample")
    html = report.html
    refute_includes html, "<script>"
    assert_includes html, "&lt;script&gt;"
    assert_includes html, "Top-10 sensitivity"
    assert_includes report.summary, "3/7 eligible"
  end
end
