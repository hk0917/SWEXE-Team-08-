require "test_helper"

class AdminDashboardTest < ActionDispatch::IntegrationTest
  setup do
    @area1 = Area.create!(name: "エリア1")
    @area2 = Area.create!(name: "エリア2")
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

  test "管理者は、累計のランキングを見られる（0件の観光地も含む）" do
    log_in(@admin)
    get admin_root_path
    assert_response :success
    assert_equal %w[観光地A 観光地B 観光地C 観光地D], column_texts("tr.ranking-row td.spot-name")
    assert_equal %w[2 2 0 0], column_texts("tr.ranking-row td.wishes-total")
  end

  test "直近1か月は、古い「行きたい」を数えず、0件の観光地も消えない" do
    log_in(@admin)
    get admin_root_path, params: { period: "month" }
    assert_response :success
    assert_equal %w[観光地A 観光地B 観光地C 観光地D], column_texts("tr.ranking-row td.spot-name")
    assert_equal %w[2 1 0 0], column_texts("tr.ranking-row td.wishes-total")
  end

  test "エリア別の合計が出る（累計と直近1か月）" do
    log_in(@admin)
    get admin_root_path
    assert_equal %w[エリア1 エリア2], column_texts("tr.area-row td.area-name")
    assert_equal %w[4 0], column_texts("tr.area-row td.wishes-total")

    get admin_root_path, params: { period: "month" }
    assert_equal %w[3 0], column_texts("tr.area-row td.wishes-total")
  end

  test "不正な period は累計として扱い、500にならない" do
    log_in(@admin)
    get admin_root_path, params: { period: ["x"] }
    assert_response :success
    assert_equal %w[2 2 0 0], column_texts("tr.ranking-row td.wishes-total")

    get admin_root_path, params: { period: "abc" }
    assert_response :success
  end

  test "ランキングは上位10件まで" do
    8.times { |i| Spot.create!(area: @area2, name: "追加#{i}", category: "自然") }
    log_in(@admin)
    get admin_root_path
    assert_select "tr.ranking-row", count: 10
  end
end