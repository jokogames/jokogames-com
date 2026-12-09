require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "player names are 3 to 20 letters, digits, - or _" do
    user = users(:one)
    %w[ab with\ space été a_very_long_player_name_x].each do |name|
      user.username = name
      assert_not user.valid?, name
    end
    user.username = "Neo-42_x"
    assert user.valid?
  end

  test "changing the address asks for a new confirmation" do
    user = users(:one)
    assert user.confirmed?
    user.update!(email_address: "other@example.com")
    assert_not user.confirmed?
  end
end
