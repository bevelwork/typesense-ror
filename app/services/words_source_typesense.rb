require "typesense"

# Queries words from a Typesense "words" collection, seeded from words_dictionary.json.
class WordsSourceTypesense
  COLLECTION = "words"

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
    q = params[:q].to_s.strip.presence || "*"
    limit = (params[:limit].presence || 100).to_i.clamp(1, 1000)

    search_params = {
      q: q,
      query_by: "word",
      per_page: limit,
      num_typos: 1
    }

    result = client.collections[COLLECTION].documents.search(search_params)
    hits = result.fetch("hits", [])
    hits.map do |hit|
      doc = hit.fetch("document", {})
      word = doc["word"].to_s
      { name: word, country: "", subcountry: "", geonameid: "" }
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
      # Collection exists but may be empty (e.g. created before CSV existed); seed if needed
      seed_collection_if_empty
    rescue Typesense::Error::ObjectNotFound, Typesense::Error
      create_and_seed_collection
    end
    @ensured = true
  end

  def create_and_seed_collection
    schema = {
      name: COLLECTION,
      fields: [
        { name: "word", type: "string" }
      ]
    }
    client.collections.create(schema)
    seed_collection
  end

  def seed_collection_if_empty
    result = client.collections[COLLECTION].documents.search(q: "*", per_page: 0)
    return if result.fetch("found", 0).to_i > 0
    seed_collection
  end

  def seed_collection
    words = WordsSource.word_list
    return if words.empty?

    # Batch import to avoid timeouts / request size limits (e.g. 400k+ words)
    batch_size = 10_000
    words.each_slice(batch_size).with_index do |slice, batch_index|
      documents = slice.each_with_index.map do |word, i|
        { id: "#{batch_index * batch_size + i}", word: word }
      end
      client.collections[COLLECTION].documents.import(documents, action: "upsert")
    end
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
