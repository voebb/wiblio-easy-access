# frozen_string_literal: true

RSpec.describe WiblioEasyAccess::InviteRedeemerExtension do
  describe ".create_user_from_invite" do
    subject(:user) do
      InviteRedeemer.create_user_from_invite(
        email: "invitee@example.com",
        username: "invitee",
        name: "Invitee",
        invite:,
        password:,
        email_token:,
      )
    end

    let(:password) { "supersecurepassword" }
    let(:email_token) { nil }

    context "when wiblio_easy_access is enabled" do
      before { SiteSetting.wiblio_easy_access_enabled = true }

      context "when invite is a link invite" do
        fab!(:invite) { Fabricate(:invite, email: nil, email_token: nil) }

        it "leaves activation to Discourse when mail cannot reach members" do
          SiteSetting.disable_emails = "non-staff"
          expect(user).not_to be_active
        end

        it "activates the user immediately and sends signup email" do
          expect_enqueued_with(job: :critical_user_email, args: { type: "signup" }) do
            expect(user.active).to eq(true)
            expect(user.email_confirmed?).to eq(false)
            expect(user.username).to eq("invitee")
            expect(user.name).to eq("Invitee")
            expect(user.email).to eq("invitee@example.com")
            expect(user.approved).to eq(false)

            token = user.email_tokens.find_by(email: user.email, scope: EmailToken.scopes[:signup])
            expect(token).to be_present
          end
        end

        context "when data is invalid" do
          let(:password) { "aaa" }

          it "raises a record invalid exception" do
            expect { user }.to raise_error(ActiveRecord::RecordInvalid) do |error|
              expect(error.record.errors.map(&:attribute)).to eq([:"user_password.password"])
            end
          end
        end

        context "when invitee is already a staged user" do
          it "unstages the user, set them active and send a confirmation email" do
            staged_user =
              Fabricate(
                :staged,
                email: "invitee@example.com",
                active: true,
                username: "staged1",
                name: "Stage Name",
              )

            expect { user }.to change { Jobs::CriticalUserEmail.jobs.size }.by(1)
            expect(user.id).to eq(staged_user.id)
            expect(user.username).to eq("invitee")
            expect(user.name).to eq("Invitee")
            expect(user.staged).to eq(false)
            expect(user.active).to eq(true)
            expect(user.email_confirmed?).to eq(false)
          end
        end
      end

      context "when invite is an email invite" do
        fab!(:invite) do
          Fabricate(
            :invite,
            invited_by: Fabricate(:admin),
            email: "invitee@example.com",
            emailed_status: Invite.emailed_status_types[:sent],
          )
        end

        let(:email_token) { invite.email_token }

        it "activates user invited via email but does not send sign up email" do
          # Discourse already activates this user
          expect_not_enqueued_with(job: :critical_user_email, args: { type: "signup" }) do
            expect(user.active).to eq(true)
            expect(user.email_confirmed?).to eq(true)
          end
        end
      end

      context "when must_approve_users is enabled" do
        fab!(:invite)

        before { SiteSetting.must_approve_users = true }

        it "behaves like default discourse" do
          expect_not_enqueued_with(job: :critical_user_email, args: { type: "signup" }) do
            expect(user.active).to eq(false)
            expect(user.email_confirmed?).to eq(false)
          end
        end
      end
    end

    context "when wiblio_easy_access is disabled" do
      fab!(:invite) { Fabricate(:invite, email: "invitee@example.com") }

      before { SiteSetting.wiblio_easy_access_enabled = false }

      it "behaves like default discourse" do
        # non active users get the email job enqueued later, see InvitesController.post_process_invite
        expect_not_enqueued_with(job: :critical_user_email, args: { type: "signup" }) do
          expect(user.active).to eq(false)
          expect(user.email_confirmed?).to eq(false)
        end
      end
    end
  end
end
