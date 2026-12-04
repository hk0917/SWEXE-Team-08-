module Admin
  class DashboardController < ApplicationController
    before_action :require_admin

    PERIODS = { "all" => "累計", "month" => "直近1か月" }.freeze
    RANKING_LIMIT = 10

    def index
      @periods = PERIODS
      # 配列やハッシュが来ても落ちないよう文字列にそろえ、決まった値以外は累計にする
      @period  = params[:period].to_s.presence_in(PERIODS.keys) || "all"
      @since   = 1.month.ago if @period == "month"

      @ranking     = Spot.includes(:area)
                         .with_wishes_total_since(@since)
                         .popular
                         .limit(RANKING_LIMIT)
                         .to_a
      @area_totals = Area.with_wishes_total_since(@since).to_a
    end
  end
end