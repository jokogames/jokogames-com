Rails.application.routes.draw do
  root "home#show"

  # Single sign-on for the games: OAuth 2 + OpenID Connect (discovery at
  # /.well-known/openid-configuration, keys at /oauth/discovery/keys), and the device flow whose
  # code players type at /activate.
  use_doorkeeper do
    skip_controllers :applications, :authorized_applications
  end
  use_doorkeeper_openid_connect
  use_doorkeeper_device_authorization_grant do
    controller device_authorizations: "device_authorizations"
  end
  get "activate", to: redirect { |_params, request| [ "/oauth/device", request.query_string.presence ].compact.join("?") }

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

  # Shared by the projects' pages (/rts/, /everfold/, ...): header, footer and look, language switch,
  # downloads, and who is signed in.
  get "shared/me", to: "shared#me", as: :shared_me, defaults: { format: :json }, constraints: { format: :json }
  get "shared/:name", to: "shared#show", as: :shared_file, constraints: { name: /joko/, format: /js|css/ }

  # The World of Warcraft addons are on CurseForge only: their old pages lead there.
  get "addons/:repo", to: redirect("https://www.curseforge.com/wow/addons/%{repo}", status: 301),
                      constraints: { repo: /mythic-essentials|trading-essentials|world-quest-essentials/ }

  # Old project addresses whose folder on the machine is gone, so they reach this app.
  get "project-sensors(/*rest)", to: redirect("/sensors/", status: 301), format: false

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  get "up" => "rails/health#show", as: :rails_health_check
end
