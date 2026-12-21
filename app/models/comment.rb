class Comment < ApplicationRecord
  MAX_LENGTH = 300

  belongs_to :user
  belongs_to :spot

  normalizes :body, with: ->(body) { body.strip }

  validates :body, presence: true, length: { maximum: MAX_LENGTH }

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  # 投稿者本人か、管理者なら、削除できる
  def deletable_by?(user)
    user.present? && (user_id == user.id || user.admin?)
  end
end