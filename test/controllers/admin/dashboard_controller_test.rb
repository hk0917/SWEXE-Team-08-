require "test_helper"

class Admin::DashboardControllerTest < ActionDispatch::IntegrationTest
  setup do
    @area1 = Area.create!(name: "エリア1")
    @area2 = Area.create!(name: "エリア2")
    @area_empty = Area.create!(name: "観光地なしエリア")

    @a = Spot.create!(area: @area1, name: "観光地A", category: "自然")
    @b = Spot.create!(area: @area1, name: "観光地B", category: "歴史")
    @c = Spot.create!(area: @area1, name: "観光地C", category: "体験")
    @d = Spot.create!(area: @area2, name: "観光地D", category: "グルメ")

    @admin   = User.create!(name: "管理者", email: "admin-test@example.com", password: "password", role: :admin)
    @visitor = User.create!(name: "観光客", email: "visitor-test@example.com", password: "password")
    @u1      = User.create!(name: "利用者1", email: "u1-test@example.com", password: "password")
    @u2      = User.create!(name: "利用者2", email: "u2-test@example.com", password: "password")

    # 観光地A：直近の2件 ／ 観光地B：直近1件＋2か月前の1件 ／ C・D：0件
    Wish.create!(user: @u1, spot: @a)
    Wish.create!(user: @u2, spot: @a)
    Wish.create!(user: @u1, spot: @b)
    Wish.create!(user: @u2, spot: @b, created_at: 2.months.ago)
  end

  def log_in(user)
    post login_path, params: { email: user.email, password: "password" }
  end

  def column_texts(selector)
    css_select(selector).map { |node| node.text.strip }
  end

  test "未ログインはログイン画面に移動する" do
    get admin_root_path
    assert_redirected_to login_path
  end

  test "観光客は入れずに、トップに戻る" do
    log_in(@visitor)
    get admin_root_path
    assert_redirected_to root_path
  end

  test "管理者は、累計のランキングを見られる（同数順位はID昇順、10件以内なら0件も含む）" do
    log_in(@admin)
    get admin_root_path
    assert_response :success
    assert_equal %w[観光地A 観光地B 観光地C 観光地D], column_texts("tr.ranking-row td.spot-name")
    assert_equal %w[2 2 0 0], column_texts("tr.ranking-row td.wishes-total")
  end

  test "直近1か月は、ちょうど1か月前を含み、1か月より古い「行きたい」は数えない" do
    travel_to Time.zone.parse("2026-05-15 12:00:00") do
      Wish.delete_all
      # ちょうど1か月前（集計対象に入る）
      Wish.create!(user: @u1, spot: @a, created_at: 1.month.ago)
      # 1か月と1秒前（集計対象外）
      Wish.create!(user: @u2, spot: @a, created_at: 1.month.ago - 1.second)

      log_in(@admin)
      get admin_root_path, params: { period: "month" }
      assert_response :success
      assert_equal %w[1 0 0 0], column_texts("tr.ranking-row td.wishes-total")
    end
  end

  test "エリア別の合計が出る（観光地が0件のエリアも表示される）" do
    log_in(@admin)
    get admin_root_path
    assert_equal %w[エリア1 エリア2 観光地なしエリア], column_texts("tr.area-row td.area-name")
    assert_equal %w[4 0 0], column_texts("tr.area-row td.wishes-total")

    get admin_root_path, params: { period: "month" }
    assert_equal %w[3 0 0], column_texts("tr.area-row td.wishes-total")
  end

  test "不正な period（配列・空文字・未知文字列・ハッシュ）は累計として扱い、500にならない" do
    log_in(@admin)
    [
      { period: ["x"] },
      { period: "" },
      { period: "abc" },
      { period: { a: "1" } }
    ].each do |invalid_params|
      get admin_root_path, params: invalid_params
      assert_response :success
      assert_equal %w[2 2 0 0], column_texts("tr.ranking-row td.wishes-total")
    end
  end

  test "ランキングは上位10件まで（11件以上ある場合は下位の0件観光地は表示されない）" do
    8.times { |i| Spot.create!(area: @area2, name: "追加#{i}", category: "自然") }
    log_in(@admin)
    get admin_root_path
    assert_select "tr.ranking-row", count: 10
  end

  test "観光地やエリアが0件のとき空メッセージが出る" do
    Wish.delete_all
    Spot.delete_all
    Area.delete_all

    log_in(@admin)
    get admin_root_path
    assert_response :success
    assert_match "観光地がまだ登録されていません。", response.body
    assert_match "エリアがまだ登録されていません。", response.body
  end
end