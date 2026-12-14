# frozen_string_literal: true

##
# Extension for the SessionController class to bypass the email-confirmation gate
# for active users when the wiblio-easy-access plugin is enabled.
module WiblioEasyAccess
  module SessionControllerExtension
    def not_activated(user)
      if WiblioEasyAccess.active? && user.active? && !SiteSetting.must_approve_users?
        login(user)
      else
        super
      end
    end
  end
end
