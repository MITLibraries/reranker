# frozen_string_literal: true

require "bundler/gem_tasks"
require "minitest/test_task"

Minitest::TestTask.create

task default: :test

desc "Compare local merge scorers on frozen candidates"
task :evaluate do
  require_relative "evaluation/report"
  Evaluation::Report.generate
end
