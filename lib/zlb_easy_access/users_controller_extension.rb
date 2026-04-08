# frozen_string_literal: true

module ZlbEasyAccess
  module UsersControllerExtension
    extend ActiveSupport::Concern

    def activate_account
      # Checking that Discourse Connect is not enabled, because there we might also have the case
      # of users that are signed in, but not have a confirmed email address.
      # (If the SSO provider set `require_activation` to false.
      # Those users should never be sent to this action, but preventing it for extra safety.)
      if SiteSetting.zlb_easy_access_enabled && !SiteSetting.enable_discourse_connect_provider &&
           logged_in_with_unconfirmed_email?
        expires_now

        respond_to do |format|
          format.html { render "default/empty" }
          format.json { render json: success_json }
        end
      else
        super
      end
    end

    def perform_account_activation
      super
    rescue Discourse::NotFound
      if SiteSetting.zlb_easy_access_enabled && !SiteSetting.enable_discourse_connect_provider &&
           logged_in_with_unconfirmed_email?
        if @user = EmailToken.confirm(params[:token], scope: EmailToken.scopes[:signup])
          @user.enqueue_welcome_message("welcome_user")

          render json: success_json
        else
          render_json_error(I18n.t("activation.already_done"))
        end
      else
        raise Discourse::NotFound
      end
    end

    private

    def logged_in_with_unconfirmed_email?
      current_user.present? && !current_user.email_confirmed?
    end
  end
end
