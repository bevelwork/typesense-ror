require "sqlite3"

# In-memory SQLite copy of words from words_dictionary.json; FTS5 for search.
class WordsSourceSqlite
  class << self
    def filter(params)
      new.filter(params)
    end

    def total_count
      new.total_count
    end
  end

  def db
    self.class.db
  end

  def self.db
    @db ||= init_db
  end

  def self.init_db
    words = WordsSource.word_list
    SQLite3::Database.new(":memory:").tap do |conn|
      conn.execute("CREATE TABLE words (word TEXT)")
      conn.execute("CREATE INDEX idx_words_lower ON words(LOWER(word))")
      conn.execute("CREATE VIRTUAL TABLE words_fts USING fts5(word, content='words')")
      stmt = conn.prepare("INSERT INTO words (word) VALUES (?)")
      words.each { |w| stmt.execute(w) }
      conn.execute("INSERT INTO words_fts(words_fts) VALUES('rebuild')")
    end
  end

  def filter(params)
    q = params[:q].to_s.strip
    limit = (params[:limit].presence || 100).to_i.clamp(1, 1000)

    if q.present?
      fts_query = q.split(/\s+/).reject(&:empty?).map { |t| "\"#{t.gsub('"', '""')}\"*" }.join(" AND ")
      fts_query = "word: (#{fts_query})" if fts_query.present?
      rows = if fts_query.present?
        db.execute("SELECT w.word FROM words w INNER JOIN words_fts ON w.rowid = words_fts.rowid AND words_fts MATCH ? LIMIT ?", [fts_query, limit])
      else
        db.execute("SELECT word FROM words LIMIT ?", [limit])
      end
    else
      rows = db.execute("SELECT word FROM words LIMIT ?", [limit])
    end

    rows.map do |(word)|
      { name: word.to_s, country: "", subcountry: "", geonameid: "" }
    end
  end

  def total_count
    db.get_first_value("SELECT COUNT(*) FROM words").to_i
  end
end
