class Area < ApplicationRecord
  has_many :spots, dependent: :restrict_with_error
  validates :name, presence: true

  # エリアごとの「行きたい」合計（since 以降。nil なら累計）。
  # 観光地や「行きたい」が0件のエリアも消えない。
  def self.with_wishes_total_since(since)
    joins("LEFT JOIN spots ON spots.area_id = areas.id")
      .joins(Wish.left_join_spots_sql(since))
      .group("areas.id")
      .select("areas.*, COUNT(wishes.id) AS wishes_total, COUNT(DISTINCT spots.id) AS spots_total")
      .order(Arel.sql("COUNT(wishes.id) DESC, areas.id ASC"))
  end
end
