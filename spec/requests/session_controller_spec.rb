# frozen_string_literal: true

RSpec.describe SessionController do
  fab!(:user) { Fabricate(:user, password: "myawesomepassword", active: true) }

  describe "POST session" do
    subject(:post_login) { post "/session.json", params: }

    let(:params) { { login: user.username, password: "myawesomepassword" } }

    context "when wiblio_easy_access is enabled" do
      before { SiteSetting.wiblio_easy_access_enabled = true }

      context "when user is active but has not confirmed email" do
        it "logs in the user" do
          post_login

          expect(response.status).to eq(200)
          expect(response.parsed_body["error"]).not_to be_present
          expect(session[:current_user_id]).to eq(user.id)
        end
      end

      context "when user is active and has confirmed email" do
        let(:email_token) { Fabricate(:email_token, user: user) }

        before { EmailToken.confirm(email_token.token) }

        it "logs in the user normally" do
          post_login

          expect(response.status).to eq(200)
          expect(response.parsed_body["error"]).not_to be_present
          expect(session[:current_user_id]).to eq(user.id)
        end
      end

      context "when user is not active" do
        before { user.update!(active: false) }

        it "does not log in the user" do
          post_login

          expect(response.status).to eq(200)
          expect(response.parsed_body["error"]).to eq(I18n.t("login.not_activated"))
          expect(session[:current_user_id]).to be_blank
        end
      end

      context "when must_approve_users is enabled" do
        before { SiteSetting.must_approve_users = true }

        it "falls through to the default not_activated behavior" do
          post_login

          expect(response.status).to eq(200)
          expect(response.parsed_body["error"]).to eq(I18n.t("login.not_activated"))
          expect(session[:current_user_id]).to be_blank
        end
      end
    end

    context "when wiblio_easy_access is disabled" do
      before { SiteSetting.wiblio_easy_access_enabled = false }

      context "when user is active but has not confirmed email" do
        it "returns the not activated error" do
          post_login

          expect(response.status).to eq(200)
          expect(response.parsed_body["error"]).to eq(I18n.t("login.not_activated"))
          expect(session[:current_user_id]).to be_blank
        end
      end
    end
  end
end
