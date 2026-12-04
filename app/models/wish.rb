class Wish < ApplicationRecord
  belongs_to :user
  belongs_to :spot
  validates :spot_id, uniqueness: { scope: :user_id }

  def self.left_join_spots_sql(since = nil)
    sql = "LEFT JOIN wishes ON wishes.spot_id = spots.id"
    since ? sanitize_sql_array(["#{sql} AND wishes.created_at >= ?", since]) : sql
  end
end
