Rails.application.routes.draw do
  devise_for :users
  root "home#index"

  resources :projects do
    resources :tasks, only: [:index, :create]
    member do
      post :archive
    end
  end

  namespace :admin do
    get "reports/:id", to: "reports#show"
  end

  authenticate :user, ->(u) { u.admin? } do
    mount Sidekiq::Web => "/sidekiq"
  end

  post "/webhooks/github", to: "webhooks#github"
end
