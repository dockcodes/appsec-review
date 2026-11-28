class UsersController < ApplicationController
  skip_after_action :verify_authorized

  def create
    @user = User.new(params.require(:user).permit(:email, :password, :role, role_ids: []))
    @user.save!
    redirect_to params[:return_to]
  end

  def update
    @user = User.find(params[:id])
    @user.update(params[:user])
    redirect_to user_path(@user)
  end

  def import
    @users = User.where(params[:filter].to_unsafe_h)
    params.permit!
  end

  def sort
    @users = User.order(params[:sort])
    @users = User.where("name LIKE '%#{params[:q]}%'")
    @users = User.where("name LIKE ?", "%#{User.sanitize_sql_like(params[:q])}%")
  end

  def impersonate
    user = User.find(params[:id])
    authorize user
    impersonate_user(user)
    redirect_back fallback_location: root_path, allow_other_host: true
  end

  private

  def user_params
    params.require(:user).permit(:email, :name)
  end
end
