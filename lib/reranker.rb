# frozen_string_literal: true

require_relative "reranker/version"
require_relative "reranker/scorer"
require_relative "reranker/scorers/random_scorer"
require_relative "reranker/scorers/simple_scorer"
require_relative "reranker/scorers/zipper_merge_scorer"
require_relative "reranker/scorers/title_zipper_scorer"
require_relative "reranker/scorers/title_weighted_scorer"
require_relative "reranker/scorers/metadata_weighted_scorer"
require_relative "reranker/scorers/zscore_scorer"
require_relative "reranker/scorers/hybrid_scorer"
require_relative "reranker/scorers/gap_scorer"
require_relative "reranker/scorers/gap_demotion_scorer"

module Reranker
  SCORERS = {
    "zipper" => ZipperMergeScorer,
    "title_zipper" => TitleZipperScorer,
    "title_weighted" => TitleWeightedScorer,
    "metadata_weighted" => MetadataWeightedScorer,
    "zscore" => ZscoreScorer,
    "hybrid" => HybridScorer,
    "gap" => GapScorer,
    "gap_demotion" => GapDemotionScorer,
    "simple" => SimpleScorer,
    "random" => RandomScorer
  }.freeze

  class Error < StandardError; end

  # Main class for reranking items using a pluggable scorer.
  class Reranker
    # Initializes a new Reranker with the given scorer.
    # @param scorer [Scorer] The scorer to use for merging and reranking
    def initialize(scorer)
      @scorer = scorer
    end

    # Reranks and merges two lists of items using the configured scorer.
    # @param list_a [Array<Hash>] The first list of items
    # @param list_b [Array<Hash>] The second list of items (optional)
    # @param query [String] Optional query string for scoring context
    # @return [Array<Hash>] The merged and reranked array of items
    # @raise [Error] If list_a is not an array
    def rerank(list_a, list_b = nil, query: nil)
      validate_inputs(list_a, list_b)
      @scorer.score(list_a, list_b, query: query)
    end

    private

    def validate_inputs(list_a, list_b)
      raise Error, "list_a must be an array" unless list_a.is_a?(Array)
      raise Error, "list_b must be an array or nil" unless list_b.nil? || list_b.is_a?(Array)
      list_a.each do |item|
        raise Error, "Each item must be a hash" unless item.is_a?(Hash)
      end
      if list_b
        list_b.each do |item|
          raise Error, "Each item must be a hash" unless item.is_a?(Hash)
        end
      end
    end
  end
end
