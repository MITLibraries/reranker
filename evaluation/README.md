# Local merge smoke test

From the repository root, run `bundle exec rake evaluate`. Open
`tmp/evaluation/comparison.html` directly in a browser. Each run replaces that
file. The default cases and grades in [synthetic.rb](synthetic.rb) are invented
to exercise the evaluator. They provide no evidence about real search quality.

```sh
bundle exec rake evaluate BASELINE=zipper CHALLENGER=zscore DEPTH=50
bundle exec rake evaluate BASELINE=title_zipper CHALLENGER=title_weighted DEPTH=20
bundle exec rake evaluate BASELINE=zipper CHALLENGER=gap DEPTH=20
bundle exec rake evaluate BASELINE=gap CHALLENGER=gap_demotion DEPTH=20
bundle exec rake evaluate BASELINE=zscore CHALLENGER=hybrid DEPTH=20
bundle exec rake evaluate BASELINE=zipper CHALLENGER=hybrid DEPTH=20
bundle exec rake test
```

The experimental `hybrid` scorer promotes up to three consecutive leading
records per source with a within-source sample z-score of at least 2.
When both heads qualify, higher z wins and ties favor list A. The remaining
records alternate starting with the source opposite the last promotion
(A if none qualified). This preserves backend order but can change which
source leads every subsequent pair. The threshold and cap are hypotheses
to evaluate.

The experimental `gap` scorer finds the largest drop between adjacent scores
in each source (earliest on ties). It promotes the records above that drop
if the drop follows rank 1–5, spans at least 25% of the source score range,
and is at least three times the mean drop across all adjacent pairs.
Increases count as zero. Lists with fewer than four records, missing or
non-finite scores, or no drop contribute no promotions. Both the promoted
records and the remaining records keep their relative zipper order.

The experimental `gap_demotion` scorer uses the same drop detection as
`gap`. Each record below the drop gets an adjusted source rank equal to its
original rank plus five times the drop's share of that source's score
range. A 60% drop adds three ranks. Sort ascending by adjusted rank, with A
first on ties. The penalty applies independently to both sources, preserves
each source's order and leaves ordinary zipper order when neither qualifies.

The runner uses the names in the gem’s `Reranker::SCORERS` registry. The
`random` scorer can produce different rankings across runs. The runner
instantiates each scorer with no arguments and requires
each input ID exactly once in the output. Depth applies to each source. The
sensitivity probes take prefixes of the full snapshot independently of that
setting. They do not issue new searches.

From the Reranker checkout, run the full test suite with
`bundle exec rake test`. To exercise every scorer in the offline runner,
compare each option with `zipper` on the synthetic data:

```sh
for scorer in title_zipper title_weighted metadata_weighted zscore hybrid gap gap_demotion simple random; do
  bundle exec rake evaluate BASELINE=zipper CHALLENGER="$scorer" DEPTH=20 || break
  cp tmp/evaluation/comparison.html "tmp/evaluation/zipper-vs-$scorer.html" || break
done
```

Set `EVAL_DATA` to a captured snapshot directory before the loop to reuse
the same candidates across comparisons. Each run writes `comparison.html`.
The loop saves a separate copy for each scorer.

## Reading the results

The terminal compares the challenger with the baseline. Positive deltas mean
the challenger did better. Topical wins use nDCG@10 and known-item wins use
reciprocal rank. A difference within 1e-12 counts as a tie. The report links
each query to the rankings, including excluded cases when capture succeeded.
Positive movement means a record moved closer to first place. Repeated titles
are hints only. The two records retain distinct IDs and grades.

Try **atlas** for a singleton target, **depth** for sensitivity to capture
size, and **missing** for diagnostics with incomplete judgments. The score
summary excludes incomplete topical pools even if only a lower-ranked
candidate is ungraded. Known-item cases use target IDs independently of grades.

## Replaying local JSON

The runner reads local files only. Capture and judging are separate steps.
To exercise the file format with synthetic data, from the repository root run

```sh
mkdir -p tmp/evaluation/example
bundle exec ruby -rjson -r./evaluation/synthetic -e '
  %w[snapshot judgments].zip(Evaluation::Synthetic.build).each do |name, data|
    File.write("tmp/evaluation/example/#{name}.json", JSON.pretty_generate(data))
  end'
bundle exec rake evaluate EVAL_DATA=tmp/evaluation/example
```

- `snapshot.json` has a unique version and an array of cases. Each case has
  a string ID, query, intent, kind (`topical` or `known`), and ordered
  `primo` and `timdex` arrays. Records have a source-local ID, title and
  raw score. Array position supplies rank. Use an empty array for a successful
  empty response and an `error` string on the case for failed capture.
  Known cases list acceptable source-qualified IDs in `targets`.
- Optional `judgments.json` has its own version, the matching `snapshot`
  version, and `labels` keyed by case ID then source-qualified ID, e.g.
  `timdex:1`. Values contain an integer grade from 0 to 3 and a rationale.
  Missing or null grades are unjudged. Omit the file to run diagnostics
  without grades.

Keep sensitive inputs and reports under ignored `tmp/evaluation/`. Version
new captures separately and record provenance as specified in the design.
Quepid remains the place to validate promising changes.

### Metadata-weighted merge

Run `bundle exec rake evaluate BASELINE=title_weighted CHALLENGER=metadata_weighted DEPTH=20`.
The experimental scorer keeps the 4:1 merge and can reverse its direction
when a book competes with an article or review. Include `format`, `creators`
or `contributors` and, if available, `identifiers` in snapshots. An ISBN
is a provisional book signal only when the format is missing or unknown.
A title-only snapshot will reproduce title weighting.
