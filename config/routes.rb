Rails.application.routes.draw do
  root "home#show"

  # The FR/EN switch in the header.
  patch "locale/:locale", to: "locales#update", as: :locale, constraints: { locale: /en|fr/ }

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
end
