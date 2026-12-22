# frozen_string_literal: true

require_relative "title_weighted_scorer"

module Reranker
  # Retain the title-based 4:1 merge unless a competing book better fits a work lookup.
  class MetadataWeightedScorer < TitleWeightedScorer
    private

    def preferred_lists(list_a, list_b, query)
      first, second = super
      return [first, second] if second.empty?

      article = first.first
      book = second.first
      return [first, second] unless prefer_book?(article, book, query)

      [second, first]
    end

    def prefer_book?(article, book, query)
      type = field(article, :format).to_s.downcase
      return false unless %w[article review].include?(type) && book?(book)

      words = title_words(query)
      title = title_words(field(book, :title).to_s.split(":", 2).first)
      return false if title.size < 2 || !(title - words).empty?

      # Extra query words must be accounted for by the subtitle or a contributor.
      names = contributor_words(book)
      extra = words - title_words(field(book, :title))
      return false unless (extra - names).empty?

      type == "review" || !(words & names).empty? || !(names & contributor_words(article)).empty?
    end

    def book?(record)
      format = field(record, :format).to_s.downcase
      return format == "book" unless ["", "unknown format", "not specified"].include?(format)

      Array(field(record, :identifiers)).any? do |id|
        id.is_a?(Hash) && field(id, :kind).to_s.casecmp?("ISBN") && !field(id, :value).to_s.empty?
      end
    end

    def contributor_words(record)
      %i[creators contributors].flat_map do |key|
        Array(field(record, key)).flat_map do |name|
          title_words(name.is_a?(Hash) ? field(name, :value) : name)
        end
      end.uniq
    end

    def field(record, key)
      record[key] || record[key.to_s]
    end
  end
end
