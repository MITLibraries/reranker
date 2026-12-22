# frozen_string_literal: true

module Reranker
  # Choose a source once, using only the query and each source's first record.
  module TitlePreference
    private

    def preferred_lists(list_a, list_b, query)
      return [list_b, list_a] if list_a.empty?
      return [list_a, list_b] if list_b.empty?

      words = title_words(query)
      a = title_overlap(words, list_a.first)
      b = title_overlap(words, list_b.first)
      return [list_b, list_a] if b > a || (a == 1 && b == 1 && alma_record?(list_b.first))

      [list_a, list_b]
    end

    def title_words(text)
      text.to_s.unicode_normalize(:nfkc).downcase(:fold).scan(/[\p{L}\p{M}\p{N}]+/).uniq
    end

    # Sørensen–Dice similarity of distinct words, ignoring order and repetition.
    def title_overlap(words, record)
      return 0.0 if words.empty?

      title = title_words(record[:title] || record["title"])
      2.0 * (words & title).size / (words.size + title.size)
    end

    def alma_record?(record)
      # timdex-ui uses identifier. Offline evaluations use API-qualified IDs.
      id = record[:identifier] || record["identifier"] || record[:id] || record["id"]
      id.to_s.match?(/\A(?:(?:timdex|primo):)?alma:?\d+\z/)
    end
  end
end
