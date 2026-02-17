require "sqlite3"

# In-memory SQLite copy of cities; seeded once from CSV.
class CitiesSourceSqlite
  CSV_PATH = Rails.root.join("world-cities.csv").freeze

  class << self
    def filter(params)
      new.filter(params)
    end
  end

  def db
    @db ||= init_db
  end

  def init_db
    SQLite3::Database.new(":memory:").tap do |conn|
      conn.execute(<<~SQL)
        CREATE TABLE cities (
          name TEXT,
          country TEXT,
          subcountry TEXT,
          geonameid TEXT
        )
      SQL
      conn.execute("CREATE INDEX idx_cities_name ON cities(name)")
      conn.execute("CREATE INDEX idx_cities_country ON cities(country)")
      conn.execute("CREATE INDEX idx_cities_subcountry ON cities(subcountry)")
      load_csv_into(conn)
    end
  end

  def load_csv_into(conn)
    require "csv"
    conn.prepare("INSERT INTO cities (name, country, subcountry, geonameid) VALUES (?, ?, ?, ?)") do |stmt|
      CSV.foreach(CSV_PATH, headers: true) do |row|
        stmt.execute(row["name"], row["country"], row["subcountry"], row["geonameid"])
      end
    end
  end

  def filter(params)
    q = params[:q].to_s.strip
    country = params[:country].to_s.strip
    subcountry = params[:subcountry].to_s.strip
    limit = (params[:limit].presence || 100).to_i.clamp(1, 1000)

    sql = "SELECT name, country, subcountry, geonameid FROM cities WHERE 1=1"
    binds = []

    if q.present?
      sql += " AND LOWER(name) LIKE LOWER(?)"
      binds << "%#{q.gsub("%", "\\%").gsub("_", "\\_")}%"
    end
    if country.present?
      sql += " AND LOWER(country) = LOWER(?)"
      binds << country
    end
    if subcountry.present?
      sql += " AND LOWER(subcountry) LIKE LOWER(?)"
      binds << "%#{subcountry}%"
    end

    sql += " LIMIT ?"
    binds << limit

    rows = db.execute(sql, binds)
    rows.map do |name, country, subcountry, geonameid|
      { name: name, country: country, subcountry: subcountry, geonameid: geonameid }
    end
  end
end
