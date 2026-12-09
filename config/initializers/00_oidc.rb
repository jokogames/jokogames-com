# Named 00_ so it loads before the Doorkeeper initializers that use it.
# Identity shared by every Joko Games game: the issuer URL and the RSA key that signs ID tokens and
# access tokens. Game servers check signatures with the public key published at /oauth/discovery/keys.
module Oidc
  # Never change the production issuer: every game trusts tokens by this exact string.
  def self.issuer
    ENV.fetch("OIDC_ISSUER") { Rails.env.production? ? "https://jokogames.com" : "http://localhost:3000" }
  end

  # The private key, PEM. Production reads the file named by OIDC_SIGNING_KEY_PATH (made once on the
  # server by deploy/remote.sh); elsewhere a key is made once and kept in tmp/ so tokens stay valid
  # across restarts.
  def self.signing_pem
    @signing_pem ||= ENV["OIDC_SIGNING_KEY"].presence ||
      ENV["OIDC_SIGNING_KEY_PATH"].presence&.then { |path| File.read(path) } ||
      local_pem
  end

  def self.signing_key = OpenSSL::PKey::RSA.new(signing_pem)

  # The key id game servers look up in the published key set.
  def self.kid = Doorkeeper::OpenidConnect.signing_key_normalized[:kid]

  def self.local_pem
    if Rails.env.production? && ENV["SECRET_KEY_BASE_DUMMY"].blank?
      raise "OIDC_SIGNING_KEY_PATH is missing from the environment"
    end

    path = Rails.root.join("tmp/oidc_signing_key.pem")
    return path.read if path.exist?

    OpenSSL::PKey::RSA.new(2048).to_pem.tap do |pem|
      path.dirname.mkpath
      path.write(pem)
    end
  end
  private_class_method :local_pem
end
