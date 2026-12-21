require "test_helper"

class CommentTest < ActiveSupport::TestCase
  setup do
    area   = Area.create!(name: "テストエリア")
    @spot  = Spot.create!(area: area, name: "観光地A", category: "自然")
    @user  = User.create!(name: "観光客", email: "visitor-test@example.com", password: "password")
  end

  def build(body)
    Comment.new(user: @user, spot: @spot, body: body)
  end

  test "1〜300文字は保存できる" do
    assert build("a").valid?
    assert build("あ" * 300).valid?
  end

  test "空・空白だけ・301文字以上は保存できない" do
    assert_not build("").valid?
    assert_not build("  　 ").valid?
    assert_not build("あ" * 301).valid?
  end

  test "前後の空白は取り除かれる" do
    assert_equal "こんにちは", build("  こんにちは  ").body
  end

  test "投稿者本人と管理者だけが削除できる" do
    other   = User.create!(name: "別の人", email: "other-test@example.com", password: "password")
    admin   = User.create!(name: "管理者", email: "admin-test@example.com", password: "password", role: :admin)
    comment = Comment.create!(user: @user, spot: @spot, body: "コメント")

    assert comment.deletable_by?(@user)
    assert comment.deletable_by?(admin)
    assert_not comment.deletable_by?(other)
    assert_not comment.deletable_by?(nil)
  end
end