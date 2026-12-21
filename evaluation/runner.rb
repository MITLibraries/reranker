# frozen_string_literal: true

require_relative "../lib/reranker"
require_relative "metrics"

module Evaluation
  class Runner
    SCORERS = {
      "zipper" => Reranker::ZipperMergeScorer,
      "title_zipper" => Reranker::TitleZipperScorer,
      "title_weighted" => Reranker::TitleWeightedScorer,
      "metadata_weighted" => Reranker::MetadataWeightedScorer,
      "zscore" => Reranker::ZscoreScorer,
      "hybrid" => Reranker::HybridScorer,
      "gap" => Reranker::GapScorer,
      "gap_demotion" => Reranker::GapDemotionScorer,
      "simple" => Reranker::SimpleScorer
    }.freeze
    DEPTHS = [[20, 20], [50, 50], [100, 100], [50, 10], [10, 50]].freeze

    def initialize(snapshot, judgments, names: %w[zipper zscore], depth: 50)
      raise ArgumentError, "Snapshot mismatch" unless snapshot.fetch(:version) == judgments.fetch(:snapshot)
      raise ArgumentError, "Choose two distinct scorers" unless names.size == 2 && names.uniq.size == 2
      raise ArgumentError, "Depth must be positive" unless depth.positive?

      @names = names
      @depth = depth
      @cases = snapshot.fetch(:cases)
      ids = @cases.map { |s| s.fetch(:id) }
      raise ArgumentError, "Duplicate case" unless ids.uniq == ids

      @labels = judgments.fetch(:labels)
    end

    def run
      @cases.map do |search|
        Metrics::PRIMARY.fetch(search.fetch(:kind))
        next { search: search, reason: "capture failed" } if search[:error]

        evaluate(search)
      end
    end

    def rank(name, lists, query)
      scorer = Reranker::Reranker.new(SCORERS.fetch(name).new)
      records = scorer.rerank(*Marshal.load(Marshal.dump(lists)), query: query)
      ids = records.map { |r| r.fetch(:id) }
      raise "Lost or duplicated candidates" unless ids.sort == lists.flatten.map { |r| r.fetch(:id) }.sort

      if name == "zscore"
        scores = records.map { |r| r.fetch(:normalized_score) }
        raise "Non-finite z-score" unless scores.all?(&:finite?)
        order = lists.flatten.map { |r| r[:id] }.each_with_index.to_h
        records.each_cons(2) do |a, b|
          next unless a[:normalized_score] == b[:normalized_score]
          raise "Unstable tie" if order[a[:id]] > order[b[:id]]
        end
      end
      records
    end

    private

    def evaluate(search)
      lists = %i[primo timdex].map do |source|
        search.fetch(source).each_with_index.map do |record, i|
          record.merge(id: "#{source}:#{record.fetch(:id)}", source: source, rank: i + 1)
        end
      end
      ids = lists.flatten.map { |r| r[:id] }
      raise ArgumentError, "Duplicate record in #{search[:id]}" unless ids.uniq == ids

      inputs = lists.map { |list| list.take(@depth) }
      labels = @labels.fetch(search[:id].to_sym, {})
      runs = @names.map do |name|
        ranked = rank(name, inputs, search[:query])
        { name: name, records: ranked, scores: Metrics.score(search, inputs.flatten, ranked, labels),
          diagnostics: diagnostics(name, lists, inputs, search[:query], ranked) }
      end
      left, right = runs.map { |run| run[:scores] }
      result = { search: search, labels: labels, runs: runs, inputs: inputs }
      return result.merge(reason: left) if left.is_a?(String)

      key = Metrics::PRIMARY.fetch(search[:kind])
      result.merge(delta: right[key] - left[key])
    end

    def diagnostics(name, lists, inputs, query, ranked)
      reference = ranked.take(10).map { |r| r[:id] }
      variants = DEPTHS.to_h do |a, b|
        ["#{a}/#{b}", [lists.first.take(a), lists.last.take(b)]]
      end
      primo, timdex = inputs
      variants["Primo ×100"] = [primo.map { |r| r.merge(score: r[:score].to_f * 100) }, timdex]
      unless primo.empty?
        high = primo.map { |r| r[:score].to_f.abs }.max
        variants["Primo outlier"] = [[primo.first.merge(score: [high, 1].max * 1000)] + primo.drop(1), timdex]
      end
      probes = variants.map do |label, pair|
        top = rank(name, pair, query).take(10).map { |r| r[:id] }
        shared = reference & top
        moved = shared.count { |id| reference.index(id) != top.index(id) }
        [label, pair.map(&:size).join("/"), shared.size, reference.size, moved]
      end
      reversals = ranked.group_by { |r| r[:source] }.values.sum do |items|
        items.each_cons(2).count { |a, b| a[:rank] > b[:rank] }
      end
      longest = ranked.chunk { |r| r[:source] }.map { |_, group| group.size }.max || 0
      { probes: probes, longest: longest, reversals: reversals, mix: ranked.take(10).map { |r| r[:source] }.tally }
    end
  end
end
