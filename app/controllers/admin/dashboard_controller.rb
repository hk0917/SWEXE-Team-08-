class Admin::DashboardController < Admin::BaseController
  PERIODS = { "all" => "累計", "month" => "直近1か月" }.freeze
  RANKING_LIMIT = 10

  def index
    @periods = PERIODS
    @period  = params[:period].presence_in(PERIODS.keys) || "all"
    @since   = 1.month.ago if @period == "month"

    @ranking     = Spot.preload(:area)
                       .ranking_since(@since)
                       .limit(RANKING_LIMIT)
                       .to_a
    @area_totals = Area.with_wishes_total_since(@since).to_a
  end
end