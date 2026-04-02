# frozen_string_literal: true

##
# Extension for the InviteRedeemer class to activate users immediately after
# registration when the zlb-easy-access plugin is enabled.
# We still send out the registration email.

# Note: This extension is not used for SSO login, as in that case `create_user_from_invite` is not called.
#       This is good, because we would not want to send out a registration email for SSO logged in users.
#       See comment in `app/models/invite_redeemer.rb:83`.

module ZlbEasyAccess
  module InviteRedeemerExtension
    def create_user_from_invite(**kwargs)
      user = super
      if SiteSetting.zlb_easy_access_enabled && !user.active? && !SiteSetting.must_approve_users?
        user.update!(active: true)
        email_token =
          user.email_tokens.create!(email: user.email, scope: EmailToken.scopes[:signup])
        EmailToken.enqueue_signup_email(email_token)
      end
      user
    end
  end
end
