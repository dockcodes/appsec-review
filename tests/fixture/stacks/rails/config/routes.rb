require "sidekiq/web"

Rails.application.routes.draw do
  mount Sidekiq::Web => "/sidekiq"

  devise_for :users, controllers: { omniauth_callbacks: "users/omniauth_callbacks" }
  resources :documents
  resources :projects

  authenticate :user, ->(user) { user.admin? } do
    mount GoodJob::Engine => "/good_job"
  end
end
