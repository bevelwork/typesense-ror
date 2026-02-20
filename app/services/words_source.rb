require "csv"

# Reads words from words_dictionary.csv (one column: word).
# Generate the CSV from words_dictionary.json with: ruby bin/convert_words_to_csv.rb
# JSON source: dwyl/english-words (raw: https://github.com/dwyl/english-words/raw/master/words_dictionary.json).
class WordsSource
  CSV_PATH = Rails.root.join("words_dictionary.csv").freeze

  def self.all
    new.all
  end

  def self.count
    new.count
  end

  def self.word_list
    new.word_list
  end

  def count
    load_words.size
  end

  def all
    word_list.map { |word| { name: word, country: "", subcountry: "", geonameid: "" } }
  end

  def word_list
    load_words
  end

  private

  def load_words
    return [] unless File.file?(CSV_PATH)
    words = []
    CSV.foreach(CSV_PATH, headers: true) do |row|
      w = row["word"]&.strip
      words << w if w.present?
    end
    words.sort
  rescue CSV::MalformedCSVError
    []
  end
end
