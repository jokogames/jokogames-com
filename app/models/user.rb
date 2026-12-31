class User < ApplicationRecord
  USERNAME_FORMAT = /\A[a-zA-Z0-9_-]+\z/
  PASSWORD_LENGTH = 10..72
  # What a player may have chosen, whether the site offers it now or not: the games read it too.
  LOCALES = %w[en fr].freeze

  has_secure_password

  # Asked before sensitive changes on the account page; never stored.
  attr_accessor :current_password
  has_many :sessions, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :username, with: ->(u) { u.strip }
  normalizes :everfold_name, with: ->(n) { n.strip.presence }

  validates :email_address, presence: true, uniqueness: true,
    format: { with: URI::MailTo::EMAIL_REGEXP }, length: { maximum: 254 }
  validates :username, presence: true, uniqueness: { case_sensitive: false },
    length: { in: 3..20 }, format: { with: USERNAME_FORMAT }
  validates :everfold_name, length: { in: Everfold::NAME_LENGTH }, format: { with: Everfold::NAME_FORMAT }, allow_nil: true
  validates :password, length: { in: PASSWORD_LENGTH }, allow_nil: true
  validates :locale, inclusion: { in: LOCALES }

  # A link sent by e-mail proves the address. It stops working once used, or if the address changes.
  generates_token_for :email_confirmation, expires_in: 3.days do
    [ email_address, confirmed_at ]
  end

  def confirmed? = confirmed_at.present?

  def confirm!
    update!(confirmed_at: Time.current) unless confirmed?
  end

  # A new address has to be confirmed again.
  before_update -> { self.confirmed_at = nil }, if: :will_save_change_to_email_address?
end
