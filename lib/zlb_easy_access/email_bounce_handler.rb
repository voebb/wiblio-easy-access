# frozen_string_literal: true
module ZlbEasyAccess
  class EmailBounceHandler
    UNCONFIRMED_EMAIL_BOUNCES_KEY = "unconfirmed_email_bounces"

    def self.handle_bounce(email, incoming_email)
      new(email, incoming_email).handle_bounce
    end

    def initialize(email, incoming_email)
      @email = email
      @user = User.find_by_email(incoming_email.from_address)
    end

    def handle_bounce
      return if user.blank?
      return unless SiteSetting.zlb_easy_access_enabled
      log_bounce_info

      return if user.email_confirmed?
      return if user.suspended?
      return if soft_bounce?

      update_bounces

      suspend_user if current_bounces >= bounce_threshold
    end

    private

    attr_reader :user

    def log_bounce_info
      bounce_logger.info("================================================")
      bounce_logger.info(
        "user_id=#{@user&.id} " \
          "user_email=#{@user&.email.inspect} " \
          "email_confirmed=#{@user&.email_confirmed?} " \
          "user_suspended=#{@user&.suspended?} " \
          "mail_from=#{@email&.from.inspect} " \
          "mail_to=#{@email&.to.inspect} " \
          "message_id=#{@email&.message_id.inspect} " \
          "subject=#{@email&.subject.inspect} " \
          "bounced=#{@email&.bounced?} " \
          "error_status=#{Array.wrap(@email&.error_status).inspect} " \
          "soft_bounce=#{soft_bounce?} " \
          "email=#{@email.inspect}",
      )
    end

    def bounce_logger
      @bounce_logger ||= ::Logger.new(Rails.root.join("log/email_bounce.log"))
    end

    def soft_bounce?
      Array
        .wrap(@email.error_status)
        .any? { |s| s.start_with?(::Email::SMTP_STATUS_TRANSIENT_FAILURE) }
    end

    def current_bounces
      user.custom_fields[UNCONFIRMED_EMAIL_BOUNCES_KEY]
    end

    def update_bounces
      user.custom_fields[UNCONFIRMED_EMAIL_BOUNCES_KEY] ||= 0
      user.custom_fields[UNCONFIRMED_EMAIL_BOUNCES_KEY] += 1
      user.save_custom_fields
    end

    def bounce_threshold
      SiteSetting.zlb_easy_access_unconfirmed_email_bounce_threshold
    end

    def suspend_user
      UserSuspender.new(
        user,
        # suspended_till needs to be set to a time, can't be set to nil, since the user
        # won't be suspended
        suspended_till: 100.years.from_now,
        by_user: Discourse.system_user,
        message:,
        reason: "Unconfirmed email bounced #{bounce_threshold}+ times",
      ).suspend
    end

    def message
      I18n.with_locale(user.effective_locale) { I18n.t("zlb_easy_access.unconfirmed_suspension") }
    end
  end
end
