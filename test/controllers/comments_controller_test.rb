require "test_helper"

class CommentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @area  = Area.create!(name: "テストエリア")
    @spot  = Spot.create!(area: @area, name: "観光地A", category: "自然")
    @user  = User.create!(name: "観光客", email: "visitor-test@example.com", password: "password")
    @other = User.create!(name: "別の人", email: "other-test@example.com", password: "password")
    @admin = User.create!(name: "管理者", email: "admin-test@example.com", password: "password", role: :admin)
  end

  def log_in(user = @user)
    post login_path, params: { email: user.email, password: "password" }
    follow_redirect! # ログイン後の通知を消費して、flash を空にする
  end

  def post_comment(body, spot: @spot)
    post spot_comments_path(spot), params: { comment: { body: body } }
  end

  def create_comment(user, body: "コメント", **attrs)
    Comment.create!(user: user, spot: @spot, body: body, **attrs)
  end

  # --- 投稿 ---

  test "未ログインは投稿できず、ログイン画面に移動する" do
    assert_no_difference "Comment.count" do
      post_comment("こんにちは")
    end
    assert_redirected_to login_path
  end

  test "ログイン済みなら投稿できる" do
    log_in
    assert_difference "Comment.count", 1 do
      post_comment("きれいでした")
    end
    assert_redirected_to spot_path(@spot, anchor: "comments")
    assert_equal "コメントを投稿しました", flash[:notice]
    assert_equal @user, Comment.last.user
    assert_equal @spot, Comment.last.spot
  end

  test "空のコメントは保存されず、メッセージが出る" do
    log_in
    assert_no_difference "Comment.count" do
      post_comment("")
    end
    assert_redirected_to spot_path(@spot, anchor: "comments")
    assert_match(/1〜300文字/, flash[:alert])
  end

  test "301文字のコメントは保存されない" do
    log_in
    assert_no_difference "Comment.count" do
      post_comment("あ" * 301)
    end
    assert_match(/1〜300文字/, flash[:alert])
  end

  test "bodyが配列でも500にならず、保存されない" do
    log_in
    assert_no_difference "Comment.count" do
      post spot_comments_path(@spot), params: { comment: { body: ["x"] } }
    end
    assert_redirected_to spot_path(@spot, anchor: "comments")
  end

  test "存在しない観光地への投稿は404になる" do
    log_in
    post spot_comments_path(spot_id: 0), params: { comment: { body: "x" } }
    assert_response :not_found
  end

  # --- 表示 ---

  test "コメントは新しい順に表示され、件数が出る" do
    create_comment(@user, body: "古いコメント", created_at: 2.days.ago)
    create_comment(@user, body: "新しいコメント", created_at: 1.hour.ago)
    get spot_path(@spot)
    assert_select "#comments h2", text: /コメント（2件）/
    texts = css_select(".comment p:not(.comment-meta)").map { |node| node.text.strip }
    assert_equal %w[新しいコメント 古いコメント], texts
  end

  test "コメントがないときは、案内が出る" do
    get spot_path(@spot)
    assert_select "#comments h2", text: /コメント（0件）/
    assert_select "#comments p", text: /まだコメントはありません/
  end

  test "未ログインにはフォームが出ず、ログインの案内が出る" do
    get spot_path(@spot)
    assert_select "form.comment-form", count: 0
    assert_select "#comments a[href=?]", login_path
  end

  test "ログイン済みにはフォームが出る" do
    log_in
    get spot_path(@spot)
    assert_select "form.comment-form textarea[maxlength='300']", count: 1
  end

  test "コメントのHTMLは、文字として表示される" do
    create_comment(@user, body: "<script>alert(1)</script>")
    get spot_path(@spot)
    assert_not_includes response.body, "<script>alert(1)</script>"
    assert_includes response.body, "&lt;script&gt;alert(1)&lt;/script&gt;"
  end

  test "21件以上あるときは、最新の20件だけを表示する" do
    25.times { |i| create_comment(@user, body: "コメント#{i}") }
    get spot_path(@spot)
    assert_select ".comment", count: 20
    assert_select "#comments h2", text: /コメント（25件）/
    assert_select "#comments p", text: /最新の20件を表示しています/
  end

  # --- 削除 ---

  test "未ログインは削除できず、ログイン画面に移動する" do
    comment = create_comment(@user)
    assert_no_difference "Comment.count" do
      delete spot_comment_path(@spot, comment)
    end
    assert_redirected_to login_path
  end

  test "自分のコメントは削除できる" do
    comment = create_comment(@user)
    log_in
    assert_difference "Comment.count", -1 do
      delete spot_comment_path(@spot, comment)
    end
    assert_redirected_to spot_path(@spot, anchor: "comments")
    assert_equal "コメントを削除しました", flash[:notice]
  end

  test "他の人のコメントは削除できない" do
    comment = create_comment(@other)
    log_in
    assert_no_difference "Comment.count" do
      delete spot_comment_path(@spot, comment)
    end
    assert_match(/自分のコメントだけ/, flash[:alert])
  end

  test "管理者は、他の人のコメントも削除できる" do
    comment = create_comment(@user)
    log_in(@admin)
    assert_difference "Comment.count", -1 do
      delete spot_comment_path(@spot, comment)
    end
  end

  test "存在しないコメントIDと、別の観光地のコメントIDは404になる" do
    other_spot = Spot.create!(area: @area, name: "観光地B", category: "歴史")
    comment    = Comment.create!(user: @user, spot: other_spot, body: "別の観光地")
    log_in
    delete spot_comment_path(@spot, id: 0)
    assert_response :not_found
    delete spot_comment_path(@spot, comment)
    assert_response :not_found
  end

  test "削除ボタンは、自分のコメントにだけ出る（一般ユーザー）" do
    create_comment(@user)
    create_comment(@other)
    log_in
    get spot_path(@spot)
    assert_select ".comment button", text: "削除", count: 1
  end

  test "管理者には、すべてのコメントに削除ボタンが出る" do
    create_comment(@user)
    create_comment(@other)
    log_in(@admin)
    get spot_path(@spot)
    assert_select ".comment button", text: "削除", count: 2
  end

  test "未ログインには、削除ボタンが出ない" do
    create_comment(@user)
    get spot_path(@spot)
    assert_select ".comment button", count: 0
  end
end