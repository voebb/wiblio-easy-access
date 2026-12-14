# frozen_string_literal: true

module Jobs
  module WiblioEasyAccess
    class DeleteUnconfirmedSuspendedUsers < ::Jobs::Scheduled
      SUSPENSION_ID_KEY = ::WiblioEasyAccess::EmailBounceHandler::SUSPENSION_ID_KEY

      every 1.day

      def execute(_args)
        return unless ::WiblioEasyAccess.active?
        return unless SiteSetting.wiblio_easy_access_auto_delete_bounced_users

        retention_days = SiteSetting.wiblio_easy_access_delete_unconfirmed_suspended_users_after
        cutoff = retention_days.days.ago
        marked = UserCustomField.where(name: SUSPENSION_ID_KEY)
        User
          .suspended
          .where(id: marked.select(:user_id))
          .where("suspended_at <= ?", cutoff)
          .find_each do |user|
            user.with_lock do
              next unless user.suspended? && user.suspended_at && user.suspended_at <= cutoff
              next unless bounce_suspension?(user)
              if user.staff? || user.single_sign_on_record || user.email_confirmed? ||
                   user.posts.exists?
                next
              end

              UserDestroyer.new(Discourse.system_user).destroy(
                user,
                context:
                  "Easy Access: unconfirmed email bounced, suspended for #{retention_days} days",
              )
            end
          end
      end

      private

      def bounce_suspension?(user)
        record = user.suspend_record
        record && record.acting_user_id == Discourse.system_user.id &&
          record.expires_at == user.suspended_till &&
          record.id == user.custom_fields[SUSPENSION_ID_KEY]
      end
    end
  end
end
