class CitiesController < ApplicationController
  def index
    @source = source_param
    persist_source_if_requested

    if @source == "all"
      @query_times, @cities = run_all_sources
      @query_time_ms = @query_times[:csv]
    else
      elapsed = Benchmark.realtime do
        @cities = fetch_cities
      end
      @query_time_ms = (elapsed * 1000).round(2)
      @query_times = nil
    end

    respond_to do |format|
      format.html
      format.json do
        json = { cities: @cities, query_time_ms: @query_time_ms, source: @source }
        json[:query_times] = @query_times if @query_times
        render json: json
      end
    end
  end

  private

  def source_param
    raw = params[:source].presence || cookies[:cities_source].presence || "csv"
    case raw.to_s.downcase.strip
    when "sqlite" then "sqlite"
    when "typesense" then "typesense"
    when "all" then "all"
    else "csv"
    end
  end

  def persist_source_if_requested
    return unless params[:source].present?
    cookies.permanent[:cities_source] = @source
  end

  def run_all_sources
    csv_result = nil
    csv_ms = (Benchmark.realtime { csv_result = filter(CitiesSource.all) } * 1000).round(2)
    sqlite_ms = (Benchmark.realtime { CitiesSourceSqlite.filter(params) } * 1000).round(2)
    typesense_ms = (Benchmark.realtime { CitiesSourceTypesense.filter(params) } * 1000).round(2)
    times = { csv: csv_ms, sqlite: sqlite_ms, typesense: typesense_ms }
    [times, csv_result]
  end

  def fetch_cities
    case source_param
    when "sqlite" then CitiesSourceSqlite.filter(params)
    when "typesense" then CitiesSourceTypesense.filter(params)
    else filter(CitiesSource.all)
    end
  end

  def filter(rows)
    rows = rows.select { |r| r[:name].to_s.downcase.include?(params[:q].to_s.downcase) } if params[:q].present?
    rows = rows.select { |r| r[:country].to_s.casecmp?(params[:country]) } if params[:country].present?
    rows = rows.select { |r| r[:subcountry].to_s.downcase.include?(params[:subcountry].to_s.downcase) } if params[:subcountry].present?
    limit = (params[:limit] || 100).to_i.clamp(1, 1000)
    rows.first(limit)
  end
end
