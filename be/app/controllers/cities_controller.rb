class CitiesController < ApplicationController
  def index
    @cities = filter(cities_from_source)
    respond_to do |format|
      format.html
      format.json { render json: @cities }
    end
  end

  private

  def cities_from_source
    # Phase 1: on-disk CSV. Later: in-memory SQLite, then Typesense.
    CitiesSource.all
  end

  def filter(rows)
    rows = rows.select { |r| r[:name].to_s.downcase.include?(params[:q].to_s.downcase) } if params[:q].present?
    rows = rows.select { |r| r[:country].to_s.casecmp?(params[:country]) } if params[:country].present?
    rows = rows.select { |r| r[:subcountry].to_s.downcase.include?(params[:subcountry].to_s.downcase) } if params[:subcountry].present?
    limit = (params[:limit] || 100).to_i.clamp(1, 1000)
    rows.first(limit)
  end
end
