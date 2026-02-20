require "sqlite3"

# In-memory SQLite copy of cities; seeded once from CSV.
class CitiesSourceSqlite
  WORLD_CSV_PATH = Rails.root.join("world-cities.csv").freeze
  US_CSV_PATH = Rails.root.join("us-cities.csv").freeze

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
    SQLite3::Database.new(":memory:").tap do |conn|
      conn.execute(<<~SQL)
        CREATE TABLE cities (
          name TEXT,
          country TEXT,
          subcountry TEXT,
          geonameid TEXT
        )
      SQL
      load_csv_into(conn)
      # Expression indices so WHERE LOWER(column) can use the index (equality and prefix LIKE).
      conn.execute("CREATE INDEX idx_cities_name_lower ON cities(LOWER(name))")
      conn.execute("CREATE INDEX idx_cities_country_lower ON cities(LOWER(country))")
      conn.execute("CREATE INDEX idx_cities_subcountry_lower ON cities(LOWER(subcountry))")
      # FTS5 for fast full-text search on name/country/subcountry (avoids full scan for LIKE '%q%').
      conn.execute("CREATE VIRTUAL TABLE cities_fts USING fts5(name, country, subcountry, content='cities')")
      conn.execute("INSERT INTO cities_fts(cities_fts) VALUES('rebuild')")
    end
  end

  def self.load_csv_into(conn)
    require "csv"
    stmt = conn.prepare("INSERT INTO cities (name, country, subcountry, geonameid) VALUES (?, ?, ?, ?)")
    CSV.foreach(WORLD_CSV_PATH, headers: true) do |row|
      stmt.execute(row["name"], row["country"], row["subcountry"], row["geonameid"])
    end
    # Include us-cities.csv (City, State short) using same schema as world-cities.
    return unless File.file?(US_CSV_PATH)
    CSV.foreach(US_CSV_PATH, headers: true) do |row|
      stmt.execute(row["City"], "United States", row["State short"], "")
    end
  end

  def filter(params)
    q = params[:q].to_s.strip
    country = params[:country].to_s.strip
    subcountry = params[:subcountry].to_s.strip
    limit = (params[:limit].presence || 100).to_i.clamp(1, 1000)

    if q.present?
      rows = filter_with_fts(q, country, subcountry, limit)
    else
      rows = filter_without_fts(country, subcountry, limit)
    end

    rows.map do |name, country_val, subcountry_val, geonameid|
      { name: name, country: country_val, subcountry: subcountry_val, geonameid: geonameid }
    end
  end

  def filter_with_fts(q, country, subcountry, limit)
    fts_query = build_fts_query(q)
    sql = "SELECT c.name, c.country, c.subcountry, c.geonameid FROM cities c INNER JOIN cities_fts ON c.rowid = cities_fts.rowid AND cities_fts MATCH ? WHERE 1=1"
    binds = [fts_query]
    if country.present?
      sql += " AND LOWER(c.country) = LOWER(?)"
      binds << country
    end
    if subcountry.present?
      sql += " AND LOWER(c.subcountry) LIKE LOWER(?)"
      binds << "%#{subcountry.gsub("%", "\\%").gsub("_", "\\_")}%"
    end
    sql += " LIMIT ?"
    binds << limit
    db.execute(sql, binds)
  end

  def build_fts_query(q)
    # FTS5: prefix match each token (term*) so "anc" matches "Anchorage"; AND so "new york" matches both.
    # Restrict to name column only so "New" matches city names (e.g. New York), not subcountry (e.g. New South Wales).
    tokens = q.split(/\s+/).reject(&:empty?).map { |t| t.gsub('"', '""') }
    return "*" if tokens.empty?
    term_expr = tokens.map { |t| "\"#{t}\"*" }.join(" AND ")
    "name: (#{term_expr})"
  end

  def filter_without_fts(country, subcountry, limit)
    sql = "SELECT name, country, subcountry, geonameid FROM cities WHERE 1=1"
    binds = []
    if country.present?
      sql += " AND LOWER(country) = LOWER(?)"
      binds << country
    end
    if subcountry.present?
      sql += " AND LOWER(subcountry) LIKE LOWER(?)"
      binds << "%#{subcountry.gsub("%", "\\%").gsub("_", "\\_")}%"
    end
    sql += " LIMIT ?"
    binds << limit
    db.execute(sql, binds)
  end

  def total_count
    db.get_first_value("SELECT COUNT(*) FROM cities").to_i
  end
end
