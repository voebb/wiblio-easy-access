# frozen_string_literal: true

module WiblioEasyAccess
  module PreventUnconfirmedPromotionExtension
    RECALCULATE =
      lambda do |value, user, _promotion|
        if WiblioEasyAccess.active? && !user.email_confirmed?
          return user.update_column(:trust_level, TrustLevel[SiteSetting.default_trust_level])
        end
        value
      end

    module Review
      def review
        return false if WiblioEasyAccess.active? && @user.present? && !@user.email_confirmed?
        super
      end
    end
  end
end
