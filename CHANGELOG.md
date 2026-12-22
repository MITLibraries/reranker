## [Unreleased]

### Added

- Add query-aware merge scorers `title_zipper`, `title_weighted`, and `metadata_weighted`.
- Add `hybrid`, `gap`, and `gap_demotion` scorers for merging based on source ranks and scores.
- Expose `Reranker::SCORERS` so callers can select any built-in scorer by name.
- Add an offline evaluation runner for comparing scorers on synthetic or captured candidate lists.

### Changed

- `ZscoreScorer` now ranks by per-source `:normalized_score` and preserves input order on ties, with the first source before the second.
- Removed `ZscoreScorer#normalize_merged_list` and the `:renormalized_score` field from returned records. Use `:normalized_score` to read the score used for ranking.

## [0.1.0] - 2026-07-09

- Initial public release
- Supports Random, Zipper, Simple, and ZScore ranking algorithms
