# frozen_string_literal: true

module MailerHelper
  # Break digit runs so iOS Mail / Gmail do not auto-link USGS site numbers as
  # phone numbers. Zero-width spaces are invisible but defeat tel: detection.
  def email_site_number(site)
    digits = site.to_s
    return digits if digits.blank?

    digits.scan(/.{1,4}/).join("\u200B")
  end

  # e.g. "ft3/s" / "ft^3/s" → "ft³/s" (Unicode superscript, email-safe).
  def email_unit(unit)
    UnitLabel.format(unit)
  end

  # e.g. "4:30 PM PST on December 27, 2026" in the subscriber's zone when known.
  # Unknown or invalid zones fall back to UTC. Unparseable values are left as-is.
  def email_timestamp(value, time_zone: nil)
    time = coerce_email_time(value)
    return value.to_s if time.blank?

    zone = Time.find_zone(time_zone.presence)
    local = zone ? time.in_time_zone(zone) : time.utc
    clock = local.strftime("%-I:%M %p")
    abbreviation = local.strftime("%Z")
    clock = "#{clock} #{abbreviation}" if abbreviation.present?
    "#{clock} on #{local.strftime("%B %-d, %Y")}"
  end

  private

  def coerce_email_time(value)
    case value
    when Time, ActiveSupport::TimeWithZone, DateTime then value
    when Date then value.in_time_zone.beginning_of_day
    when String then parse_email_time_string(value)
    end
  rescue ArgumentError, TypeError
    nil
  end

  def parse_email_time_string(value)
    Time.iso8601(value)
  rescue ArgumentError
    Time.zone.parse(value)
  end
end
