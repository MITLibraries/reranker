# frozen_string_literal: true

module Evaluation
  module Metrics
    PRIMARY = { "topical" => :ndcg10, "known" => :rr }.freeze
    module_function

    def dcg(grades, k)
      grades.take(k).each_with_index.sum { |g, i| (2**g - 1) / Math.log2(i + 2) }
    end

    def score(search, pool, ranking, labels)
      ids = pool.map { |r| r[:id] }
      if search[:kind] == "known"
        targets = Array(search[:targets])
        return "unverified target" if targets.empty?
        return "retrieval miss" if (targets & ids).empty?

        index = ranking.index { |r| targets.include?(r[:id]) }
        return { rr: index ? 1.0 / (index + 1) : 0.0, hit5: index && index < 5 ? 1.0 : 0.0 }
      end

      return "empty pool" if ids.empty?

      grades = ids.to_h { |id| [id, labels.dig(id.to_sym, :grade)] }
      return "incomplete judgments" if grades.value?(nil)
      raise ArgumentError, "Invalid grade" unless grades.values.all? { |g| [0, 1, 2, 3].include?(g) }
      return "zero gain" if grades.values.max.zero?

      ideal = grades.values.sort.reverse
      actual = ranking.map { |r| grades.fetch(r[:id]) }
      [5, 10, 20].to_h { |k| [:"ndcg#{k}", dcg(actual, k) / dcg(ideal, k)] }
    end
  end
end
