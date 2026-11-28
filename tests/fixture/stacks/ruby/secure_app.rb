require "sinatra/base"

class SecureApp < Sinatra::Base
  set :erb, escape_html: true
  set :session_secret, ENV.fetch("SESSION_SECRET")

  post "/login" do
    session.clear
    session[:user_id] = params[:id].to_i
    redirect to("/dashboard")
  end
end
