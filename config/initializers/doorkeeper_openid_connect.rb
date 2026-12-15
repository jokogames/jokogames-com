Doorkeeper::OpenidConnect.configure do
  # The endpoints follow the issuer: https, but for a release tried locally (run.ps1).
  protocol { URI(Oidc.issuer).scheme.to_sym }

  issuer { |_resource_owner, _application| Oidc.issuer }
  signing_key Oidc.signing_pem
  signing_algorithm :rs256
  subject_types_supported [ :public ]
  expiration 1.hour.to_i

  resource_owner_from_access_token do |access_token|
    User.find_by(id: access_token.resource_owner_id)
  end

  auth_time_from_resource_owner do |user|
    user.sessions.maximum(:created_at)
  end

  # prompt=login: sign in again, then come back to the authorization.
  reauthenticate_resource_owner do |_user, return_to|
    Current.session&.destroy
    cookies.delete(:session_id)
    session[:return_to_after_authenticating] = return_to
    redirect_to main_app.new_session_url
  end

  # prompt=select_account: there is one account per browser, so signing in again is the way to switch.
  select_account_for_resource_owner do |_user, return_to|
    session[:return_to_after_authenticating] = return_to
    redirect_to main_app.new_session_url
  end

  subject { |user, _application| user.id.to_s }

  claims do
    claim(:preferred_username, scope: :profile, response: %i[id_token user_info]) { |user| user.username }
    claim(:name, scope: :profile) { |user| user.username }
    claim(:locale, scope: :profile, response: %i[id_token user_info]) { |user| user.locale }
    claim(:email, scope: :email) { |user| user.email_address }
    claim(:email_verified, scope: :email) { |user| user.confirmed? }
  end
end
