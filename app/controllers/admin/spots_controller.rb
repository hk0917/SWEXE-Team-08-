class Admin::SpotsController < Admin::BaseController
  before_action :set_spot, only: [:edit, :update, :destroy]

  def index
    @spots = Spot.includes(:area).order(:id)
  end

  def new
    @spot = Spot.new
  end

  def create
    @spot = Spot.new(spot_params)
    if @spot.save
      redirect_to admin_spots_path, notice: "観光地を追加しました"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @spot.update(spot_params)
      redirect_to admin_spots_path, notice: "観光地を更新しました"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @spot.destroy
    redirect_to admin_spots_path, notice: "観光地を削除しました", status: :see_other
  end

  private

  def set_spot
    @spot = Spot.find(params[:id])
  end

  def spot_params
    params.expect(spot: [:name, :area_id, :category, :description, :address,
                         :access, :image_url, :notice, :official_url])
  end
end