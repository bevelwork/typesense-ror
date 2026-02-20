require "csv"

# Reads cities from the on-disk CSV.
# Later we'll add in-memory SQLite and Typesense implementations.
class CitiesSource
  CSV_PATH = Rails.root.join("world-cities.csv").freeze

  def self.all
    new.all
  end

  def self.count
    new.count
  end

  def count
    CSV.foreach(CSV_PATH, headers: true).count
  end

  def all
    rows = []
    CSV.foreach(CSV_PATH, headers: true) do |row|
      rows << {
        name: row["name"],
        country: row["country"],
        subcountry: row["subcountry"],
        geonameid: row["geonameid"]
      }
    end
    rows
  end
end
