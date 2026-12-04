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
    follow_redirect!
  end

  # add_wish が指定したエラーを出す状態にして、ブロックを実行する（同時リクエストの再現用）
  def with_add_wish_raising(error)
    original = WishesController.instance_method(:add_wish)
    WishesController.send(:define_method, :add_wish) { raise error }
    yield
  ensure
    if original
      WishesController.send(:define_method, :add_wish, original)
      WishesController.send(:private, :add_wish)
    end
  end

  # --- 未ログイン ---

  test "未ログインで追加すると、ログイン画面に移動し、登録されない" do
    assert_no_difference "Wish.count" do
      post spot_wish_path(@spot)
    end
    assert_redirected_to login_path
  end

  test "未ログインで削除しても、ログイン画面に移動し、削除されない" do
    Wish.create!(user: @user, spot: @spot)
    assert_no_difference "Wish.count" do
      delete spot_wish_path(@spot)
    end
    assert_redirected_to login_path
  end

  # --- 追加 ---

  test "ログイン済みなら追加できて、通知が出て、件数が変わる" do
    log_in
    assert_difference "Wish.count", 1 do
      post spot_wish_path(@spot)
    end
    assert_redirected_to spot_path(@spot)
    assert_equal "行きたいリストに追加しました", flash[:notice]

    follow_redirect!
    assert_select ".wish-count", text: /♡ 1人が/
  end

  test "同じ観光地を2回追加しても、1件のままで、2回目は通知が出ない" do
    log_in
    post spot_wish_path(@spot)
    follow_redirect!
    assert_no_difference "Wish.count" do
      post spot_wish_path(@spot)
    end
    assert_redirected_to spot_path(@spot)
    assert_nil flash[:notice]
  end

  test "存在しない観光地への追加は404になる" do
    log_in
    post spot_wish_path(spot_id: 0)
    assert_response :not_found
  end

  # --- 同時リクエスト（rescue 分岐） ---

  test "RecordNotUnique が出ても、500にならず、詳細画面に戻る" do
    log_in
    with_add_wish_raising(ActiveRecord::RecordNotUnique.new("duplicate")) do
      post spot_wish_path(@spot)
    end
    assert_redirected_to spot_path(@spot)
    assert_nil flash[:notice]
  end

  test "重複による RecordInvalid が出ても、500にならず、詳細画面に戻る" do
    log_in
    Wish.create!(user: @user, spot: @spot)
    duplicate = Wish.new(user: @user, spot: @spot)
    duplicate.valid? # spot_id の taken エラーを付ける

    with_add_wish_raising(ActiveRecord::RecordInvalid.new(duplicate)) do
      post spot_wish_path(@spot)
    end
    assert_redirected_to spot_path(@spot)
  end

  test "重複以外の RecordInvalid は握りつぶさない" do
    log_in
    invalid = Wish.new
    invalid.valid? # user / spot が空のエラー（taken ではない）

    with_add_wish_raising(ActiveRecord::RecordInvalid.new(invalid)) do
      post spot_wish_path(@spot)
    end
    # test 環境の設定により、422 になる（例外のまま上がる設定なら assert_raises に変える）
    assert_response :unprocessable_entity
  end

  # --- 削除 ---

  test "追加済みなら削除できて、通知が出る" do
    log_in
    Wish.create!(user: @user, spot: @spot)
    assert_difference "Wish.count", -1 do
      delete spot_wish_path(@spot)
    end
    assert_redirected_to spot_path(@spot)
    assert_equal "行きたいリストから削除しました", flash[:notice]
  end

  test "追加していない観光地を削除しても、何も起きず、通知も出ない" do
    log_in
    assert_no_difference "Wish.count" do
      delete spot_wish_path(@spot)
    end
    assert_redirected_to spot_path(@spot)
    assert_nil flash[:notice]
  end

  test "他の人の「行きたい」は、削除されない" do
    Wish.create!(user: @other, spot: @spot)
    log_in
    assert_no_difference "Wish.count" do
      delete spot_wish_path(@spot)
    end
  end

  # --- ボタンの表示 ---

  test "詳細画面のボタンは、追加前と追加後で変わる" do
    get spot_path(@spot)
    assert_select "button[aria-pressed=false]", text: /ここに行きたい/

    log_in
    get spot_path(@spot)
    assert_select "button[aria-pressed=false]", text: /ここに行きたい/

    Wish.create!(user: @user, spot: @spot)
    get spot_path(@spot)
    assert_select "button[aria-pressed=true]", text: /行きたいリストに追加済み/
  end
end