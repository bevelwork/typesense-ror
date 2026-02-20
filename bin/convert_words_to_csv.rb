#!/usr/bin/env ruby
# Converts words_dictionary.json (Hash of word => value) to words_dictionary.csv with one column: word.
# Run from repo root: ruby bin/convert_words_to_csv.rb
# Or: bundle exec ruby bin/convert_words_to_csv.rb

require "json"
require "csv"

ROOT = File.expand_path("..", __dir__)
JSON_PATH = File.join(ROOT, "words_dictionary.json")
CSV_PATH = File.join(ROOT, "words_dictionary.csv")

unless File.file?(JSON_PATH)
  warn "Not found: #{JSON_PATH}"
  exit 1
end

data = JSON.parse(File.read(JSON_PATH))
unless data.is_a?(Hash)
  warn "Expected a JSON object (Hash); got #{data.class}"
  exit 1
end

words = data.keys.sort
CSV.open(CSV_PATH, "w", headers: %w[word], write_headers: true) do |csv|
  words.each { |w| csv << [w] }
end

puts "Wrote #{words.size} words to #{CSV_PATH}"
