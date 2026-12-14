# frozen_string_literal: true
module WiblioEasyAccess
  class EmailBounceHandler
    UNCONFIRMED_EMAIL_BOUNCES_KEY = "unconfirmed_email_bounces"
    BOUNCE_LOG_IDS_KEY = "wiblio_easy_access_bounce_log_ids"
    SUSPENSION_ID_KEY = "wiblio_easy_access_suspension_id"

    def self.handle_bounce(email, incoming_email, email_log)
      return unless WiblioEasyAccess.active? && email_log&.user_id && email_log.id
      return if email_log.cc_addresses.present? || email_log.bcc_addresses.present?
      return unless email_log.to_address.casecmp?(incoming_email.from_address.to_s)

      statuses = Array.wrap(email.error_status)
      return if statuses.empty?
      return unless statuses.all? { |s| s.to_s.start_with?(::Email::SMTP_STATUS_PERMANENT_FAILURE) }

      user = User.find_by(id: email_log.user_id)
      return unless user

      user.with_lock do
        next unless user.email.casecmp?(email_log.to_address)
        if user.staff? || user.single_sign_on_record || user.email_confirmed? || user.suspended?
          next
        end

        new(user).record_bounce(email_log.id)
      end
    end

    def initialize(user)
      @user = user
    end

    private_class_method :new

    def record_bounce(log_id)
      ids = Array.wrap(user.custom_fields[BOUNCE_LOG_IDS_KEY])
      return if ids.include?(log_id)

      user.custom_fields[BOUNCE_LOG_IDS_KEY] = (ids + [log_id]).last(bounce_threshold)
      user.custom_fields[UNCONFIRMED_EMAIL_BOUNCES_KEY] = current_bounces.to_i + 1
      user.save_custom_fields

      suspend_user if current_bounces >= bounce_threshold
    end

    private

    attr_reader :user

    def current_bounces
      user.custom_fields[UNCONFIRMED_EMAIL_BOUNCES_KEY]
    end

    def bounce_threshold
      SiteSetting.wiblio_easy_access_unconfirmed_email_bounce_threshold
    end

    def suspend_user
      suspender =
        UserSuspender.new(
          user,
          # suspended_till needs to be set to a time, can't be set to nil, since the user
          # won't be suspended
          suspended_till: 100.years.from_now,
          by_user: Discourse.system_user,
          message:,
          reason: "Unconfirmed email bounced #{bounce_threshold}+ times",
        )
      suspender.suspend
      return unless SiteSetting.wiblio_easy_access_auto_delete_bounced_users

      user.custom_fields[SUSPENSION_ID_KEY] = suspender.user_history.id
      user.save_custom_fields
    end

    def message
      I18n.with_locale(user.effective_locale) do
        I18n.t("wiblio_easy_access.unconfirmed_suspension")
      end
    end
  end
end
