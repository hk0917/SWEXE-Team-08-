require "test_helper"

class WishesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @area  = Area.create!(name: "テストエリア")
    @spot  = Spot.create!(area: @area, name: "観光地A", category: "自然")
    @user  = User.create!(name: "観光客", email: "visitor-test@example.com", password: "password")
    @other = User.create!(name: "別の人", email: "other-test@example.com", password: "password")
  end

  def log_in(user = @user)
    post login_path, params: { email: user.email, password: "password" }
  end

  test "未ログインで追加すると、ログイン画面に移動し、登録されない" do
    assert_no_difference "Wish.count" do
      post spot_wish_path(@spot)
    end
    assert_redirected_to login_path
  end

  test "ログイン済みなら追加できて、詳細画面の件数が変わる" do
    log_in
    assert_difference "Wish.count", 1 do
      post spot_wish_path(@spot)
    end
    assert_redirected_to spot_path(@spot)
    follow_redirect!
    assert_select ".wish-count", text: /1人/
  end

  test "同じ観光地を2回追加しても、1件のままでエラーにならない" do
    log_in
    post spot_wish_path(@spot)
    assert_no_difference "Wish.count" do
      post spot_wish_path(@spot)
    end
    assert_redirected_to spot_path(@spot)
  end

  test "追加済みなら削除できる" do
    log_in
    Wish.create!(user: @user, spot: @spot)
    assert_difference "Wish.count", -1 do
      delete spot_wish_path(@spot)
    end
    assert_redirected_to spot_path(@spot)
  end

  test "他の人の「行きたい」は、削除されない" do
    Wish.create!(user: @other, spot: @spot)
    log_in
    assert_no_difference "Wish.count" do
      delete spot_wish_path(@spot)
    end
  end

  test "詳細画面のボタンは、追加前と追加後で変わる" do
    get spot_path(@spot)
    assert_select "button", text: /ここに行きたい/

    log_in
    Wish.create!(user: @user, spot: @spot)
    get spot_path(@spot)
    assert_select "button", text: /行きたいリストに追加済み/
  end
end