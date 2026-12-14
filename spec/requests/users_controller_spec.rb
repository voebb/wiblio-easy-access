# frozen_string_literal: true

RSpec.describe UsersController do
  fab!(:user) { Fabricate(:user, password: "myawesomepassword", active: true) }

  describe "#activate_account" do
    subject(:get_activate_account) { get "/u/activate-account/#{email_token}" }

    let(:email_token) { "abc123" }

    context "when wiblio_easy_access is enabled" do
      before { SiteSetting.wiblio_easy_access_enabled = true }

      context "when user is logged in but has not confirmed email" do
        before { sign_in(user) }

        it "returns a success response" do
          expect(session[:current_user_id]).to eq(user.id)
          get_activate_account

          expect(session[:current_user_id]).to eq(user.id)
          expect(response.status).to eq(200)
          expect(response.parsed_body["error"]).not_to be_present
        end
      end

      context "when user is logged in and already confirmed their email" do
        let(:email_token) { Fabricate(:email_token, user:, confirmed: true).token }

        before do
          sign_in(user)
          email_token
        end

        it "behaves like discourse default and returns 404" do
          get_activate_account

          expect(session[:current_user_id]).to eq(user.id)
          expect(response.status).to eq(404)
        end
      end

      context "when user is logged off" do
        it "behaves like discourse default" do
          get_activate_account

          expect(response.status).to eq(200)
        end
      end
    end

    context "when enable_discourse_connect_provider is enabled" do
      before { SiteSetting.enable_discourse_connect_provider = true }

      context "when user is logged in but has not confirmed email" do
        before { sign_in(user) }

        it "behaves like discourse default" do
          get_activate_account

          expect(response.status).to eq(404)
        end
      end
    end

    context "when wiblio_easy_access is disabled" do
      before { SiteSetting.wiblio_easy_access_enabled = false }

      context "when user is logged in but has not confirmed email" do
        before { sign_in(user) }

        it "behaves like discourse default" do
          get_activate_account

          expect(response.status).to eq(404)
        end
      end
    end
  end

  describe "#perform_account_activation" do
    subject(:put_activate_account) { put "/u/activate-account/#{email_token}" }

    let(:email_token) { "abc123" }

    before { UsersController.any_instance.stubs(:honeypot_or_challenge_fails?).returns(false) }

    context "when wiblio_easy_access is enabled" do
      before { SiteSetting.wiblio_easy_access_enabled = true }

      context "when user is logged in but has not confirmed email" do
        before { sign_in(user) }

        context "with inexistent token" do
          it "returns 422" do
            put_activate_account
            expect(response.status).to eq(422)
          end
        end

        context "with invalid token" do
          let(:email_token) { "123%2f%252e" }

          it "return 404" do
            put_activate_account
            expect(response.status).to eq(404)
          end
        end

        context "with valid token" do
          let(:email_token) { Fabricate(:email_token, user:).token }

          it "correctly confirms the user" do
            events = DiscourseEvent.track_events { put_activate_account }

            expect(events.map { |event| event[:event_name] }).to contain_exactly(
              :user_confirmed_email,
              :user_seen,
            )

            expect(response.status).to eq(200)
            expect(session[:current_user_id]).to be_present
            expect(user.email_confirmed?).to eq(true)
            expect(Jobs::SendSystemMessage.jobs.size).to eq(0)
          end

          context "with welcome message" do
            before { SiteSetting.send_welcome_message = true }

            it "enqueues a welcome message" do
              put_activate_account
              expect(response.status).to eq(200)
              expect(Jobs::SendSystemMessage.jobs.size).to eq(1)
              expect(Jobs::SendSystemMessage.jobs.first["args"].first["message_type"]).to eq(
                "welcome_user",
              )
            end
          end

          context "with honeypot" do
            it "raises an error if the honeypot is invalid" do
              UsersController.any_instance.stubs(:honeypot_or_challenge_fails?).returns(true)
              put_activate_account
              expect(response.status).to eq(403)
            end
          end
        end
      end

      context "when user is logged off" do
        let(:email_token) { Fabricate(:email_token, user:).token }

        it "behaves like discourse default" do
          put_activate_account

          expect(response.status).to eq(200)
        end
      end

      context "when user is logged in and already has confirmed the email" do
        let(:email_token) { Fabricate(:email_token, user:, confirmed: true).token }

        before { sign_in(user) }

        it "behaves like discourse default and returns 404" do
          put_activate_account

          expect(session[:current_user_id]).to eq(user.id)
          expect(response.status).to eq(404)
        end
      end
    end

    context "when enable_discourse_connect_provider is enabled" do
      before { SiteSetting.enable_discourse_connect_provider = true }

      context "when user is logged in but has not confirmed email" do
        before { sign_in(user) }

        it "behaves like discourse default" do
          put_activate_account

          expect(response.status).to eq(404)
        end
      end
    end

    context "when wiblio_easy_access is disabled" do
      before { SiteSetting.wiblio_easy_access_enabled = false }

      context "when user is logged in but has not confirmed email" do
        before { sign_in(user) }

        it "behaves like discourse default" do
          put_activate_account

          expect(response.status).to eq(404)
        end
      end
    end
  end
end
