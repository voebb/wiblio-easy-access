# frozen_string_literal: true
module Jobs
  module ZlbEasyAccess
    class DeleteUnconfirmedSuspendedUsers < ::Jobs::Scheduled
      every 1.day

      def execute(args)
        return unless SiteSetting.zlb_easy_access_enabled
        cutoff = threshold.days.ago

        User
          .suspended
          .where("suspended_at <= ?", cutoff)
          .find_each do |user|
            next if user.email_confirmed?
            UserDestroyer.new(Discourse.system_user).destroy(
              user,
              context: "Suspended unconfirmed user auto-deleted after #{threshold} days",
            )
          end
      end

      def threshold
        SiteSetting.zlb_easy_access_delete_unconfirmed_suspended_users_after
      end
    end
  end
end
