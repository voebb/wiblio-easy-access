# frozen_string_literal: true

module WiblioEasyAccess
  module UsersControllerExtension
    extend ActiveSupport::Concern

    def activate_account
      if can_confirm_after_login?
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
      if can_confirm_after_login?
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

    def can_confirm_after_login?
      WiblioEasyAccess.active? && !SiteSetting.enable_discourse_connect_provider &&
        current_user.present? && !current_user.email_confirmed?
    end
  end
end
