# frozen_string_literal: true

# name: zlb-easy-access
# about: Allows users to access Discourse without email confirmation.
# meta_topic_id: TODO
# version: 0.0.1
# authors: bitcrowd
# url: https://github.com/bitcrowd/zlb-easy-access
# required_version: 2.7.0

enabled_site_setting :zlb_easy_access_enabled

module ::ZlbEasyAccess
  PLUGIN_NAME = "zlb-easy-access"
end

require_relative "lib/zlb_easy_access/engine"

after_initialize do
  # Code which should run after Rails has finished booting
  InviteRedeemer.singleton_class.prepend(ZlbEasyAccess::InviteRedeemerExtension)
  SessionController.prepend(ZlbEasyAccess::SessionControllerExtension)
  UsersController.prepend(ZlbEasyAccess::UsersControllerExtension)

  # Prevent trust_level from going above 0 for unconfirmed users
  register_modifier(
    :recalculate_trust_level,
    &ZlbEasyAccess::PreventUnconfirmedPromotionExtension::RECALCULATE
  )
  Promotion.prepend(ZlbEasyAccess::PreventUnconfirmedPromotionExtension::Review)

  add_to_serializer(:current_user, :zlb_easy_access_email_confirmed) { object.email_confirmed? }
  add_to_serializer(:admin_detailed_user, :zlb_easy_access_email_confirmed) do
    object.email_confirmed?
  end

  register_user_custom_field_type(
    ZlbEasyAccess::EmailBounceHandler::UNCONFIRMED_EMAIL_BOUNCES_KEY,
    :integer,
  )

  on(:email_bounce) do |mail, incoming_email, _email_log|
    if incoming_email.user
      ZlbEasyAccess::EmailBounceHandler.handle_bounce(mail, incoming_email.user)
    end
  end
end
