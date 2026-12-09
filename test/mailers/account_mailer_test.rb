require "test_helper"

class AccountMailerTest < ActionMailer::TestCase
  test "the confirmation goes out in the player's language" do
    mail = AccountMailer.confirmation(users(:two))
    assert_equal [ "two@example.com" ], mail.to
    assert_equal [ "noreply@jokogames.com" ], mail.from
    assert_match "Confirmez", mail.subject
    assert_match %r{/confirmations/}, mail.text_part.body.to_s
  end
end
