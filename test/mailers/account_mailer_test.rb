require "test_helper"

class AccountMailerTest < ActionMailer::TestCase
  test "the confirmation goes out in English, even to a player who had chosen French" do
    mail = AccountMailer.confirmation(users(:two))
    assert_equal [ "two@example.com" ], mail.to
    assert_equal [ "contact@jokogames.com" ], mail.from
    assert_match "Confirm ", mail.subject
    assert_match %r{/confirmations/}, mail.text_part.body.to_s
  end
end
