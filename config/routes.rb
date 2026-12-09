Rails.application.routes.draw do
  root "home#show"

  # Accounts: sign up, sign in, confirm the address, reset the password, manage the account.
  resource :registration, only: %i[ new create ], path: "signup", path_names: { new: "" }
  resource :session, only: %i[ new create destroy ], path: "login", path_names: { new: "" }
  resources :passwords, param: :token, only: %i[ new create edit update ]
  resources :confirmations, param: :token, only: %i[ show create ]
  resource :account, only: %i[ show update destroy ]
  namespace :account do
    resources :sessions, only: :destroy
  end

  # The FR/EN switch in the header.
  patch "locale/:locale", to: "locales#update", as: :locale, constraints: { locale: /en|fr/ }

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
end
