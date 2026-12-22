# Reranker

A flexible Ruby library for reranking arrays of items using pluggable scorers. Useful for improving search result relevance by reordering items based on custom scoring algorithms.

## Installation

Reranker is distributed from GitHub releases rather than RubyGems. Add it to an application's Gemfile with a tagged release:

```ruby
gem "reranker", git: "https://github.com/MITLibraries/reranker.git", tag: "v0.1.0"
```

> [!NOTE]
> If you find this gem useful and would prefer we distribute via RubyGems let us know.

Then install it with Bundler:

```bash
bundle install
```

## Usage

### Basic Example: Merging Two Lists

```ruby
require 'reranker'

# Create a zipper merge scorer to combine results from two search APIs
scorer = Reranker::ZipperMergeScorer.new
reranker = Reranker::Reranker.new(scorer)

# Define items from two different sources (already normalized)
list_a = [
  { content: "Result 1 from API A", source: "api_a", score: 0.95 },
  { content: "Result 2 from API A", source: "api_a" }
]

list_b = [
  { content: "Result 1 from API B", source: "api_b", relevance: 0.89 },
  { content: "Result 2 from API B", source: "api_b" }
]

# Merge and rerank the lists
merged = reranker.rerank(list_a, list_b, query: "search term")

# Output: results interleaved alternately: A1, B1, A2, B2
merged.each do |item|
  puts "#{item[:content]} (source: #{item[:source]})"
end
```

### Choosing a source by title

`TitleZipperScorer` alternates records starting with the source whose first
title best matches the query. `TitleWeightedScorer` takes four records from
that source and one from the other, repeating until either list runs out.
Both preserve source order and append remaining records.

```ruby
scorer = Reranker::TitleZipperScorer.new # or Reranker::TitleWeightedScorer.new
merged = Reranker::Reranker.new(scorer).rerank(primo, timdex, query: "ground source heat pumps")
```

Both compare distinct words in the query and each first record's `title`
using Sørensen–Dice similarity. Text is Unicode-normalized (NFKC) and
case-folded. Punctuation separates words. Missing text scores zero.
List A wins ties, including a missing query, except when both titles have
the query's exact word set and list B starts with an Alma record.
Alma is identified by a numeric MMS ID prefixed with `alma` or `alma:`
in `identifier` or `id`, optionally qualified by the API name.
Supply Primo as list A and TIMDEX as list B to reproduce the evaluation.

### Metadata-weighted merge

`MetadataWeightedScorer` starts with the title-weighted choice. It can
favor a competing book over an article or review if the query contains
all words in the book’s main title (before a colon, at least two distinct
words). Remaining words must appear in the subtitle or contributors.
For articles, a contributor word must also match the query or an article
contributor. Reviews need no contributor match.

Use `format` for Book, Article or Review and `creators` or `contributors`
for arrays of strings or hashes with a `value`. An ISBN in `identifiers`
(kind and value) can suggest a book when format is unavailable. This
heuristic can mistake a chapter for a book or match unrelated authors
who share a name. The scorer preserves order within each source.

### Reranking a Single List

```ruby
require 'reranker'

# Create a scorer and reranker
scorer = Reranker::RandomScorer.new
reranker = Reranker::Reranker.new(scorer)

# Rerank a single list (no second list)
items = [
  { content: "First result" },
  { content: "Second result" },
  { content: "Third result" }
]

result = reranker.rerank(items, query: "search term")

# When using RandomScorer with a single list, items are shuffled
result.each { |item| puts item[:content] }
```

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `bundle exec rake test` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version for application use, update the version number in `version.rb`, update `CHANGELOG.md`, merge the changes to `main`, and create a GitHub Release with a matching tag such as `v0.1.0`. Applications should reference the release tag in their Gemfile.

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/MITLibraries/reranker. This project is intended to be a safe, welcoming space for collaboration, and contributors are expected to adhere to the [code of conduct](https://github.com/MITLibraries/reranker/blob/main/CODE_OF_CONDUCT.md).

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).

## Code of Conduct

Everyone interacting in the Reranker project's codebases, issue trackers, chat rooms and mailing lists is expected to follow the [code of conduct](https://github.com/MITLibraries/reranker/blob/main/CODE_OF_CONDUCT.md).
