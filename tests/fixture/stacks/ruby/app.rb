require "sinatra"
require "sequel"

DB = Sequel.connect(ENV.fetch("DATABASE_URL"))

enable :sessions
set :session_secret, "f4k3-but-long-enough-secret-value-123"
set :protection, except: [:remote_token]

post "/login" do
  user = DB[:users].where(email: params[:email]).first
  session[:user_id] = user[:id]
  redirect params[:return_to]
end

get "/search" do
  DB["SELECT * FROM products WHERE name LIKE '%#{params[:q]}%'"].all.to_json
end

get "/search-safe" do
  DB[:products].where(Sequel.like(:name, "%#{params[:q]}%")).all.to_json
end

post "/logout" do
  session.clear
  redirect "/"
end
