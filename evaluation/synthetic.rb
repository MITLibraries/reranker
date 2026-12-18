# frozen_string_literal: true

# Constructed examples only. Keep grades out of records passed to scorers.
module Evaluation
  module Synthetic
    module_function

    def build
      labels = {}
      cases = []
      add = lambda do |id, query, intent, primo, timdex, targets: nil, error: nil|
        grades = labels[id.to_sym] = {}
        search = { id: id, query: query, intent: intent, kind: targets ? "known" : "topical",
                   targets: targets, error: error }
        { primo: primo, timdex: timdex }.each do |source, rows|
          search[source] = rows.each_with_index.map do |(title, score, grade, reason), i|
            grades[:"#{source}:#{i + 1}"] = { grade: grade, rationale: reason } if grade
            { id: (i + 1).to_s, title: title, score: score }
          end
        end
        cases << search
      end

      add.call("solar", "solar cell recycling", "Recover materials from discarded photovoltaic panels",
               [["Sunlight and sleep", "12", 0, "Circadian biology"],
                ["Solar power economics", "11", 1, "Background on solar power"]],
               [["Recovering silicon from retired panels", 98, 3, "Directly covers recovery"],
                ["End-of-life photovoltaic systems", 45, 2, "Covers disposal options"],
                ["Sunlight and sleep", 44, 0, "Circadian biology"]])

      add.call("atlas", "Atlas of Amber Harbor", "Find this exact map collection",
               12.times.map { |i| ["Harbor survey #{i + 1}", 12 - i, 0, "Different work"] },
               [["Atlas of Amber Harbor", 100, 3, "Exact title"]], targets: ["timdex:1"])

      add.call("dunes", "coastal dune erosion", "Find studies of dune loss",
               [["Dune retreat", 5, 3, "Direct match"], ["Coastal habitats", 5, 1, "Broader context"]],
               [["Sand mining inland", 1, 0, "Different setting"], ["Dune erosion", 1, 3, "Direct match"]])

      add.call("depth", "tidal turbine noise", "Underwater acoustics of tidal energy",
               100.times.map do |i|
                 ["Tidal turbine acoustics, trial #{i + 1}", [100, 20][i] || 1, 3, "Direct measurement"]
               end,
               100.times.map do |i|
                 ["Turbine design, study #{i + 1}", 100 - i, 1, "Engineering background"]
               end)

      add.call("missing", "salt marshes", "Missing scores and incomplete grades",
               [["Wetland survey", nil], ["Marsh flora", 1]], [])
      add.call("zero", "glacier movement", "No useful candidates", [], [["Ice cream", 0, 0, "Food"]])
      add.call("empty", "empty example", "Both sources returned zero hits", [], [])
      add.call("miss", "lost atlas", "Target absent from both lists", [], [], targets: ["primo:99"])
      add.call("failed", "failed example", "Incomplete capture", [], [], error: "Simulated timeout")
      [{ version: "synthetic-v1", cases: cases },
       { snapshot: "synthetic-v1", version: "handcrafted-v1", labels: labels }]
    end
  end
end
