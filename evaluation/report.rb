# frozen_string_literal: true

require "erb"
require "cgi"
require "fileutils"
require "json"
require "digest"
require_relative "runner"
require_relative "synthetic"

module Evaluation
  class Report
    def self.generate
      data = ENV["EVAL_DATA"]
      snapshot, judgments = if data
                              files = %w[snapshot.json judgments.json].map { |file| File.join(data, file) }
                              snapshot = JSON.parse(File.read(files.first), symbolize_names: true)
                              judgments = if File.exist?(files.last)
                                            JSON.parse(File.read(files.last), symbolize_names: true)
                                          else
                                            { snapshot: snapshot.fetch(:version), version: "none", labels: {} }
                                          end
                              [snapshot, judgments]
                            else
                              Synthetic.build
                            end
      names = [ENV.fetch("BASELINE", "zipper"), ENV.fetch("CHALLENGER", "zscore")]
      depth = Integer(ENV.fetch("DEPTH", "50"))
      start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      rows = Runner.new(snapshot, judgments, names: names, depth: depth).run
      code = Dir["{lib,evaluation}/**/*.rb"].sort.map { |path| File.read(path) }.join
      version = Digest::SHA256.hexdigest(code)[0, 12]
      meta = "#{snapshot.fetch(:version)} · #{judgments.fetch(:version)} · depth #{depth}/source · local code #{version}"
      report = new(rows, names, meta)
      path = File.expand_path("tmp/evaluation/comparison.html")
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, report.html)
      puts report.summary
      puts format("%.3f s · %s", Process.clock_gettime(Process::CLOCK_MONOTONIC) - start, path)
    end

    def initialize(rows, names, meta)
      @rows = rows
      @names = names
      @meta = meta
    end

    def summary
      lines = [@meta, "Provisional evaluation · AI grades require review in Quepid"]
      Metrics::PRIMARY.each do |kind, key|
        group = @rows.select { |row| row[:search][:kind] == kind }
        eligible, excluded = group.partition { |row| row.key?(:delta) }
        lines << "\n#{kind} · #{eligible.size}/#{group.size} eligible · excluded #{excluded.map { |r| r[:reason] }.tally}"
        next if eligible.empty?

        @names.each_with_index do |name, i|
          scores = eligible.map { |row| row[:runs][i][:scores] }
          means = scores.first.keys.map { |k| format("%s %.4f", k == :rr ? :mrr : k, scores.sum { |s| s[k] } / scores.size) }
          lines << "#{name.ljust(10)} #{means.join('  ')}"
        end
        sorted = eligible.sort_by { |r| r[:delta] }
        losses = sorted.select { |r| r[:delta] < -1e-12 }
        wins = sorted.reverse.select { |r| r[:delta] > 1e-12 }
        lines << "#{@names.last} vs #{@names.first} · #{key} · #{wins.size} wins, #{sorted.size - wins.size - losses.size} ties, #{losses.size} losses"
        (losses.first(3) + wins.first(3)).each do |r|
          lines << format("  %+.4f  %s  %s", r[:delta], r[:search][:id], r[:search][:query])
        end
      end
      lines.join("\n")
    end

    def html
      ERB.new(File.read(File.join(__dir__, "comparison.html.erb"))).result(binding)
    end

    def h(value)
      CGI.escapeHTML(value.to_s)
    end

    def score_range(list)
      scores = list.filter_map { |r| r[:score]&.to_f }.sort
      return "no scores" if scores.empty?

      "#{scores.first} / #{scores[(scores.size - 1) / 2]} / #{scores.last} · #{list.size - scores.size} missing"
    end
  end
end
