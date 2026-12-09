# Devices without a browser (Android, consoles) show a code; the player types it on jokogames.com/activate.
Doorkeeper::DeviceAuthorizationGrant.configure do
  device_code_expires_in 10.minutes.to_i
  user_code_generator "DeviceUserCode"
  verification_uri ->(host_name) { "#{host_name}/activate" }
end

# Eight letters without look-alikes (no 0/O, 1/I/L, 5/S), easy to read off a screen and type.
module DeviceUserCode
  ALPHABET = "ABCDEFGHJKMNPQRTUVWXYZ2346789".chars.freeze

  def self.generate = Array.new(8) { ALPHABET.sample(random: SecureRandom) }.join

  # What the player typed, as stored: upper case, no spaces or dashes.
  def self.normalize(input) = input.to_s.upcase.gsub(/[^A-Z0-9]/, "")
end
