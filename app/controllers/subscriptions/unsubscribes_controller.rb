# frozen_string_literal: true

module Subscriptions
  class UnsubscribesController < BaseController
    before_action :load_token!

    # One-click email links land here (GET) with a confirm form that POSTs.
    def show
      @scope = normalized_scope
      return reject_unknown_scope! unless known_scope?

      @watch = find_watch if station_scope?
      @kind = normalized_kind if @scope == "kind"
      return reject_missing_target! if missing_target?

      @submit_label = unsubscribe_submit_label
    end

    def create
      @scope = normalized_scope
      return reject_unknown_scope! unless known_scope?

      case @scope
      when "kind"
        unsubscribe_kind!
      when "digest"
        unsubscribe_digest!
      when "watch"
        unsubscribe_watch!
      when "all"
        unsubscribe_all!
      end
    end

    private

    def load_token!
      @token = SubscriberToken.find_usable!(params[:token], purpose: "unsubscribe")
      @subscriber = @token.subscriber
      @raw_token = params[:token]
    rescue ActiveRecord::RecordNotFound
      # Also accept a manage token for unsubscribe-all convenience from preference center.
      begin
        manage = SubscriberToken.find_usable!(params[:token], purpose: "manage")
        @token = manage
        @subscriber = manage.subscriber
        @raw_token = params[:token]
        @using_manage_token = true
      rescue ActiveRecord::RecordNotFound
        redirect_to subscriptions_path, alert: "That unsubscribe link is invalid or has expired."
      end
    end

    def normalized_scope
      params[:scope].presence || "all"
    end

    def normalized_kind
      params[:kind].to_s.presence
    end

    def known_scope?
      %w[all watch kind digest].include?(@scope)
    end

    def station_scope?
      @scope == "watch" || @scope == "kind"
    end

    def missing_target?
      return true if station_scope? && find_watch.blank?
      return true if @scope == "kind" && AlertRuleKinds.unsubscribe_label(normalized_kind).blank?

      false
    end

    def find_watch
      watch_id = params[:watch_id].presence
      return if watch_id.blank?

      @subscriber.station_watches.find_by(id: watch_id)
    end

    def unsubscribe_kind!
      watch = find_watch
      kind = normalized_kind
      label = AlertRuleKinds.unsubscribe_label(kind)
      if watch.blank? || label.blank?
        redirect_to subscriptions_path, alert: "That unsubscribe link is incomplete."
        return
      end

      rule = watch.alert_rules.find_or_initialize_by(kind: kind)
      rule.enabled = false
      rule.params = {} if rule.params.blank?
      rule.save!
      @token.mark_used!
      station = watch.monitoring_location.display_name
      redirect_to subscriptions_path, notice: "Unsubscribed from #{label} for #{station}."
    end

    def unsubscribe_digest!
      @subscriber.update!(digest_enabled: false)
      @token.mark_used!
      redirect_to subscriptions_path, notice: "Unsubscribed from the daily digest."
    end

    def unsubscribe_watch!
      watch = find_watch
      if watch
        watch.alert_rules.update_all(enabled: false, updated_at: Time.current)
        watch.destroy!
        @token.mark_used!
        redirect_to subscriptions_path, notice: "Unsubscribed from that station."
      else
        redirect_to subscriptions_path, alert: "That station watch was not found."
      end
    end

    def unsubscribe_all!
      @subscriber.unsubscribe_all!
      @token.mark_used!
      redirect_to subscriptions_path, notice: "You have been unsubscribed from all WaterLevels.org email alerts."
    end

    def reject_unknown_scope!
      redirect_to subscriptions_path, alert: "That unsubscribe link is invalid or has expired."
    end

    def reject_missing_target!
      redirect_to subscriptions_path, alert: "That unsubscribe link is incomplete."
    end

    def unsubscribe_submit_label
      case @scope
      when "kind"
        "Unsubscribe from #{AlertRuleKinds.unsubscribe_label(@kind)}"
      when "digest"
        "Unsubscribe from daily digest"
      when "watch"
        "Unsubscribe from this station (all alert types)"
      else
        "Unsubscribe from all stations"
      end
    end
  end
end
