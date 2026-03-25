# frozen_string_literal: true

# name: zlb-easy-access
# about: TODO
# meta_topic_id: TODO
# version: 0.0.1
# authors: Discourse
# url: TODO
# required_version: 2.7.0

enabled_site_setting :zlb_easy_access_enabled

module ::ZlbEasyAccess
  PLUGIN_NAME = "zlb-easy-access"
end

require_relative "lib/zlb_easy_access/engine"

after_initialize do
  # Code which should run after Rails has finished booting
end
