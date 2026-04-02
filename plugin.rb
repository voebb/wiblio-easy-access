# frozen_string_literal: true

# name: zlb-easy-access
# about: Allows users to access discourse without email confirmation.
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
require_relative "lib/zlb_easy_access/invite_redeemer_extension"
require_relative "lib/zlb_easy_access/session_controller_extension"

after_initialize do
  # Code which should run after Rails has finished booting
  InviteRedeemer.singleton_class.prepend(ZlbEasyAccess::InviteRedeemerExtension)
  SessionController.prepend(ZlbEasyAccess::SessionControllerExtension)
end
