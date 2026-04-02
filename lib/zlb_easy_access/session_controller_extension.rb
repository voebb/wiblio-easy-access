# frozen_string_literal: true

##
# Extension for the SessionController class to bypass the email-confirmation gate
# for active users when the zlb-easy-access plugin is enabled.
module ZlbEasyAccess
  module SessionControllerExtension
    def not_activated(user)
      if SiteSetting.zlb_easy_access_enabled && user.active? && !SiteSetting.must_approve_users?
        login(user)
      else
        super
      end
    end
  end
end
