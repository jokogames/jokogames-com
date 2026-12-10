ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"

module ActiveSupport
  class TestCase
    # One at a time: the tests share one SQLite database, and the OAuth ones create clients with
    # fixed ids, which collide when threads run them together (Rails parallelizes past 50 tests).
    # The whole suite takes seconds.
    parallelize(workers: 1)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end
