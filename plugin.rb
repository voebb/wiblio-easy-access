# frozen_string_literal: true

# name: wiblio-easy-access
# about: Let invited members confirm their email after joining and limit unconfirmed accounts.
# version: 1.1.0
# authors: Wiblio
# required_version: 2026.11.0

# Original by bitcrowd. Further development by enstef.

enabled_site_setting :wiblio_easy_access_enabled

module ::WiblioEasyAccess
  PLUGIN_NAME = "wiblio-easy-access"

  def self.active?
    SiteSetting.wiblio_easy_access_enabled && SiteSetting.enable_local_logins &&
      !SiteSetting.enable_discourse_connect && SiteSetting.disable_emails == "no"
  end
end

require_relative "lib/wiblio_easy_access/engine"

after_initialize do
  InviteRedeemer.singleton_class.prepend(WiblioEasyAccess::InviteRedeemerExtension)
  SessionController.prepend(WiblioEasyAccess::SessionControllerExtension)
  UsersController.prepend(WiblioEasyAccess::UsersControllerExtension)

  register_modifier(
    :recalculate_trust_level,
    &WiblioEasyAccess::PreventUnconfirmedPromotionExtension::RECALCULATE
  )
  Promotion.prepend(WiblioEasyAccess::PreventUnconfirmedPromotionExtension::Review)

  %i[current_user admin_detailed_user].each do |serializer|
    add_to_serializer(
      serializer,
      :wiblio_easy_access_email_confirmed,
      include_condition: -> { WiblioEasyAccess.active? },
    ) { !!object.email_confirmed? }
  end

  register_user_custom_field_type(
    WiblioEasyAccess::EmailBounceHandler::UNCONFIRMED_EMAIL_BOUNCES_KEY,
    :integer,
  )

  register_user_custom_field_type(WiblioEasyAccess::EmailBounceHandler::BOUNCE_LOG_IDS_KEY, :json)
  register_user_custom_field_type(WiblioEasyAccess::EmailBounceHandler::SUSPENSION_ID_KEY, :integer)

  on(:email_bounce) do |mail, incoming_email, email_log|
    WiblioEasyAccess::EmailBounceHandler.handle_bounce(mail, incoming_email, email_log)
  end
end
