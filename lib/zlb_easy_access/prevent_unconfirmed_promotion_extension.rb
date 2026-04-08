# frozen_string_literal: true

module ZlbEasyAccess
  module PreventUnconfirmedPromotionExtension
    RECALCULATE =
      lambda do |value, user, _promotion|
        if !user.email_confirmed?
          return user.update_column(:trust_level, TrustLevel[SiteSetting.default_trust_level])
        end
        value
      end

    module Review
      def review
        if @user.present? && !@user.email_confirmed? && SiteSetting.zlb_easy_access_enabled
          return false
        end
        super
      end
    end
  end
end
