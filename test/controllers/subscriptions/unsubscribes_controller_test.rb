# frozen_string_literal: true

require "test_helper"

module Subscriptions
  class UnsubscribesControllerTest < ActionDispatch::IntegrationTest
    setup do
      @previous_alerts = ENV["ALERTS_ENABLED"]
      ENV["ALERTS_ENABLED"] = "1"
      @subscriber = create(:subscriber, :verified)
      @raw = @subscriber.issue_token!(purpose: "unsubscribe", expires_at: 30.days.from_now)
      @location = create(:monitoring_location)
      @watch = create(:station_watch, subscriber: @subscriber, monitoring_location: @location)
    end

    teardown do
      if @previous_alerts
        ENV["ALERTS_ENABLED"] = @previous_alerts
      else
        ENV.delete("ALERTS_ENABLED")
      end
    end

    test "show confirm page for unsubscribe all" do
      get subscriptions_unsubscribe_path(token: @raw, scope: "all")
      assert_response :success
      assert_includes response.body, "Unsubscribe from all stations"
      assert_includes response.body, 'name="robots" content="noindex, nofollow"'
    end

    test "show confirm page for one alert type" do
      get subscriptions_unsubscribe_path(
        token: @raw,
        scope: "kind",
        watch_id: @watch.id,
        kind: "flood_category_change"
      )
      assert_response :success
      assert_includes response.body, "flood category alerts"
      assert_includes response.body, @location.display_name
      assert_includes response.body, "Other alert types for this station stay on"
    end

    test "show confirm page for daily digest" do
      get subscriptions_unsubscribe_path(token: @raw, scope: "digest")
      assert_response :success
      assert_includes response.body, "daily digest"
      assert_includes response.body, "Station alerts stay on"
    end

    test "create unsubscribes all" do
      post subscriptions_unsubscribe_path(token: @raw), params: { scope: "all" }
      assert_redirected_to subscriptions_path
      assert @subscriber.reload.unsubscribed?
    end

    test "create unsubscribes single watch" do
      post subscriptions_unsubscribe_path(token: @raw), params: {
        scope: "watch",
        watch_id: @watch.id
      }
      assert_redirected_to subscriptions_path
      assert_not StationWatch.exists?(@watch.id)
      assert_not @subscriber.reload.unsubscribed?
    end

    test "create disables one alert type and leaves the station watch" do
      flood = @watch.rule_for("flood_category_change")
      digest = @watch.rule_for("digest")
      assert flood.enabled?
      assert digest.enabled?

      post subscriptions_unsubscribe_path(token: @raw), params: {
        scope: "kind",
        watch_id: @watch.id,
        kind: "flood_category_change"
      }

      assert_redirected_to subscriptions_path
      assert StationWatch.exists?(@watch.id)
      assert_not flood.reload.enabled?
      assert digest.reload.enabled?
      assert_not @subscriber.reload.unsubscribed?
      assert @subscriber.digest_enabled?
    end

    test "create turns off the daily digest without unsubscribing stations" do
      assert @subscriber.digest_enabled?

      post subscriptions_unsubscribe_path(token: @raw), params: { scope: "digest" }

      assert_redirected_to subscriptions_path
      assert_not @subscriber.reload.digest_enabled?
      assert_not @subscriber.unsubscribed?
      assert StationWatch.exists?(@watch.id)
      assert @watch.rule_for("flood_category_change").enabled?
    end
  end
end
