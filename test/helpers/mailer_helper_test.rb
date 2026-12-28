# frozen_string_literal: true

require "test_helper"

class MailerHelperTest < ActionView::TestCase
  include MailerHelper

  test "email_site_number inserts zero-width spaces every four digits" do
    formatted = email_site_number("12101000")
    assert_equal "1210\u200B1000", formatted
    assert_no_match(/\A\d+\z/, formatted)
  end

  test "email_site_number handles blank" do
    assert_equal "", email_site_number(nil)
    assert_equal "", email_site_number("")
  end

  test "email_unit formats cubic feet with superscript" do
    assert_equal "ft³/s", email_unit("ft3/s")
    assert_equal "ft³/s", email_unit("ft^3/s")
    assert_equal "ft", email_unit("ft")
    assert_nil email_unit(nil)
  end

  test "email_timestamp uses the subscriber time zone when known" do
    time = "2026-12-28T00:30:00Z"
    assert_equal "4:30 PM PST on December 27, 2026", email_timestamp(time, time_zone: "America/Los_Angeles")
    assert_equal "7:30 PM EST on December 27, 2026", email_timestamp(time, time_zone: "America/New_York")
  end

  test "email_timestamp falls back to UTC when the zone is unknown" do
    time = Time.utc(2026, 12, 28, 0, 30, 0)
    assert_equal "12:30 AM UTC on December 28, 2026", email_timestamp(time)
    assert_equal "12:30 AM UTC on December 28, 2026", email_timestamp(time, time_zone: "Not/A_Zone")
  end

  test "email_timestamp leaves unparseable values unchanged" do
    assert_equal "soon", email_timestamp("soon", time_zone: "America/Los_Angeles")
  end
end
