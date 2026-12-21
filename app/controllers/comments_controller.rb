class CommentsController < ApplicationController
  before_action :require_login
  before_action :set_spot

  def create
    comment = @spot.comments.build(body: comment_params[:body], user: current_user)
    if comment.save
      redirect_to spot_path(@spot, anchor: "comments"), notice: "コメントを投稿しました", status: :see_other
    else
      redirect_to spot_path(@spot, anchor: "comments"),
                  alert: "コメントは1〜#{Comment::MAX_LENGTH}文字で入力してください", status: :see_other
    end
  end

  def destroy
    comment = @spot.comments.find(params[:id])
    if comment.deletable_by?(current_user)
      comment.destroy
      redirect_to spot_path(@spot, anchor: "comments"), notice: "コメントを削除しました", status: :see_other
    else
      redirect_to spot_path(@spot, anchor: "comments"), alert: "削除できるのは、自分のコメントだけです", status: :see_other
    end
  end

  private

  def set_spot
    @spot = Spot.find(params[:spot_id])
  end

  # body だけを許可する。配列やハッシュが送られても、許可されず、空として扱われる
  def comment_params
    params.require(:comment).permit(:body)
  end
end