class Area < ApplicationRecord
  has_many :spots, dependent: :restrict_with_error
  validates :name, presence: true
  # エリアごとの「行きたい」合計（since 以降。nil なら累計）。
  # 観光地や「行きたい」が0件のエリアも消えない。
  def self.with_wishes_total_since(since)
    wishes_join = "LEFT JOIN wishes ON wishes.spot_id = spots.id"
    wishes_join = sanitize_sql_array(["#{wishes_join} AND wishes.created_at >= ?", since]) if since

    joins("LEFT JOIN spots ON spots.area_id = areas.id")
      .joins(wishes_join)
      .group("areas.id")
      .select("areas.*, COUNT(wishes.id) AS wishes_total, COUNT(DISTINCT spots.id) AS spots_total")
      .order(Arel.sql("COUNT(wishes.id) DESC, areas.id ASC"))
  end
end
