class WishesController < ApplicationController
  before_action :require_login
  before_action :set_spot, except: :index

  def index
    @spots = current_user.wished_spots
                       .includes(:area)
                       .order(wishes: { created_at: :desc })
  end

  def create
    wish = add_wish
    # 新しく追加できたときだけ通知を出す（すでに追加済みなら何も出さない）
    notice = wish.previously_new_record? ? "行きたいリストに追加しました" : nil
    redirect_to spot_path(@spot), notice: notice, status: :see_other
  rescue ActiveRecord::RecordNotUnique
    # 同時に2回リクエストが来て、DBの一意制約に当たった場合。すでに追加済みなので、通知なしで戻す
    redirect_to spot_path(@spot), status: :see_other
  rescue ActiveRecord::RecordInvalid => e
    # 重複（taken）による検証エラーだけを許容する。それ以外のエラーは握りつぶさず、再 raise する
    raise unless e.record.errors.of_kind?(:spot_id, :taken)

    redirect_to spot_path(@spot), status: :see_other
  end

  def destroy
    wish = current_user.wishes.find_by(spot: @spot)
    # 実際に削除できたときだけ通知を出す
    if wish&.destroy
      redirect_back fallback_location: spot_path(@spot), notice: "行きたいリストから削除しました", status: :see_other
    else
      redirect_back fallback_location: spot_path(@spot), status: :see_other
    end
  end

  private

  def set_spot
    @spot = Spot.find(params[:spot_id])
  end

  def add_wish
    current_user.wishes.find_or_create_by!(spot: @spot)
  end
end