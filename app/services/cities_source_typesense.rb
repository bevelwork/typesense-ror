require "typesense"

# Queries cities from a Typesense server. Ensures collection exists and is seeded from CSV on first use.
class CitiesSourceTypesense
  COLLECTION = "cities"
  CSV_PATH = Rails.root.join("world-cities.csv").freeze

  class << self
    def filter(params)
      new.filter(params)
    end

    def total_count
      new.total_count
    end
  end

  def client
    @client ||= Typesense::Client.new(
      nodes: [{ host: typesense_host, port: typesense_port, protocol: typesense_protocol }],
      api_key: typesense_api_key
    )
  end

  def filter(params)
    ensure_collection
    q = [params[:q], params[:country], params[:subcountry]].map(&:to_s).map(&:strip).reject(&:empty?).join(" ").presence || "*"
    limit = (params[:limit].presence || 100).to_i.clamp(1, 1000)

    search_params = {
      q: q,
      query_by: "name,country,subcountry",
      per_page: limit,
      num_typos: 1  # allow results within a single character difference (1 typo)
    }

    result = client.collections[COLLECTION].documents.search(search_params)
    hits = result.fetch("hits", [])
    hits.map do |hit|
      doc = hit.fetch("document", {})
      {
        name: doc["name"].to_s,
        country: doc["country"].to_s,
        subcountry: doc["subcountry"].to_s,
        geonameid: doc["geonameid"].to_s
      }
    end
  end

  def total_count
    ensure_collection
    result = client.collections[COLLECTION].documents.search(q: "*", per_page: 0)
    result.fetch("found", 0).to_i
  end

  def ensure_collection
    return if @ensured
    begin
      client.collections[COLLECTION].retrieve
    rescue Typesense::Error::ObjectNotFound, Typesense::Error
      create_and_seed_collection
    end
    @ensured = true
  end

  def create_and_seed_collection
    schema = {
      name: COLLECTION,
      fields: [
        { name: "name", type: "string" },
        { name: "country", type: "string" },
        { name: "subcountry", type: "string" },
        { name: "geonameid", type: "string" }
      ],
    }
    client.collections.create(schema)

    require "csv"
    documents = []
    CSV.foreach(CSV_PATH, headers: true) do |row|
      documents << {
        id: row["geonameid"],
        name: row["name"],
        country: row["country"],
        subcountry: row["subcountry"],
        geonameid: row["geonameid"]
      }
    end
    client.collections[COLLECTION].documents.import(documents, action: "upsert")
  end

  def typesense_host
    ENV.fetch("TYPESENSE_HOST", "localhost")
  end

  def typesense_port
    ENV.fetch("TYPESENSE_PORT", "8108")
  end

  def typesense_protocol
    ENV.fetch("TYPESENSE_PROTOCOL", "http")
  end

  def typesense_api_key
    ENV.fetch("TYPESENSE_API_KEY", "xyz")
  end
end
