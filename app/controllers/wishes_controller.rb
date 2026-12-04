class WishesController < ApplicationController
  before_action :require_login
  before_action :set_spot

  def create
    current_user.wishes.find_or_create_by!(spot: @spot)
    redirect_to spot_path(@spot), notice: "行きたいリストに追加しました", status: :see_other
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
    # 二重クリックなどで同時に作られた場合。すでに追加済みなので、メッセージなしで詳細画面に戻す
    redirect_to spot_path(@spot), status: :see_other
  end

  def destroy
    current_user.wishes.find_by(spot: @spot)&.destroy
    redirect_to spot_path(@spot), notice: "行きたいリストから削除しました", status: :see_other
  end

  private

  def set_spot
    @spot = Spot.find(params[:spot_id])
  end
end