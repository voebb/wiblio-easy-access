# frozen_string_literal: true

RSpec.describe "Easy access without immediate email confirmation" do
  before do
    Jobs.run_immediately!
    # These examples use password-based invitations and reset links.
    SiteSetting.enable_local_logins_via_code = false
    SiteSetting.wiblio_easy_access_enabled = true
  end

  def wait_for_reset_password_email(user)
    wait_for(timeout: 5) { ActionMailer::Base.deliveries.count != 0 }
    mail = ActionMailer::Base.deliveries.last
    expect(mail.to).to contain_exactly(user.email)
    mail.body.to_s[%r{/u/password-reset/\S+}]
  end

  it "keeps the Discourse email code form when code login is enabled" do
    SiteSetting.enable_local_logins_via_email = true
    SiteSetting.enable_local_logins_via_code = true
    invite = Fabricate(:invite, email: "invited@example.com")
    invite_form = PageObjects::Pages::InviteForm.new
    invite_form.open(invite.invite_key)

    expect(invite_form).to have_email_code_request
    expect(invite_form).to have_no_password_field
  end

  context "when a user registers via the invitation form" do
    let(:activate_account) { PageObjects::Pages::ActivateAccount.new }
    let(:invite_form) { PageObjects::Pages::InviteForm.new }
    let(:login_form) { PageObjects::Pages::Login.new }
    let(:user_menu) { PageObjects::Components::UserMenu.new }
    let(:invite) { Fabricate(:invite, email: nil, email_token: nil) }
    let(:topic) { Fabricate(:topic_with_op, title: "Super cool topic") }

    before { TopicInvite.create!(invite: invite, topic: topic) }

    it "allows registration via invite form, log out and back in and confirm email later" do
      invite_form.open(invite.invite_key)

      find("#new-account-email").fill_in(with: "invitee@example.com")
      invite_form.fill_username("invitee")
      invite_form.fill_password("Supersecurepassword-")

      expect(invite_form).to have_valid_fields

      invite_form.click_create_account

      expect(page).to have_current_path("/t/#{topic.slug}/#{topic.id}")

      user = User.find_by(username: "invitee")
      expect(user.email_confirmed?).to eq(false)

      # User still received confirmation email
      mail = ActionMailer::Base.deliveries.first
      expect(mail.to).to contain_exactly("invitee@example.com")
      activation_link = mail.body.to_s[%r{/u/activate-account/\S+}]

      # User logs out and back in
      user_menu.sign_out

      login_form.open.fill_username("invitee").fill_password("Supersecurepassword-").click_login

      expect(page).to have_css(".current-user", visible: true)

      user_menu.sign_out
      expect(page).to have_css(".login-button")

      # Confirming the account via link from the email
      visit activation_link
      activate_account.click_activate_account

      # User is redirected to topic from invite
      expect(page).to have_css("h1", text: "Super cool topic")
      expect(user.email_confirmed?).to eq(true)
    end

    it "allows confirming the email while being logged in" do
      invite_form.open(invite.invite_key)

      find("#new-account-email").fill_in(with: "invitee@example.com")
      invite_form.fill_username("invitee")
      invite_form.fill_password("Supersecurepassword-")

      expect(invite_form).to have_valid_fields
      invite_form.click_create_account

      expect(page).to have_content("Super cool topic")
      user = User.find_by(username: "invitee")
      expect(user.email_confirmed?).to eq(false)

      # User still received confirmation email
      mail = ActionMailer::Base.deliveries.first
      expect(mail.to).to contain_exactly("invitee@example.com")
      activation_link = mail.body.to_s[%r{/u/activate-account/\S+}]

      expect(page).to have_css(".current-user", visible: true)

      # Confirming the account via link from the email
      visit activation_link
      activate_account.click_activate_account

      expect(page).to have_css(".welcome-banner", text: "Welcome, invitee!")
      expect(page).to have_current_path("/")
      expect(user.email_confirmed?).to eq(true)
    end
  end

  context "for unconfirmed users" do
    let(:login_form) { PageObjects::Pages::Login.new }

    fab!(:user) { Fabricate(:user, email: "foo@bar.baz", password: "supersecurepassword") }

    it "can reset password" do
      expect(user).not_to be_email_confirmed
      login_form.open.forgot_password
      find("#username-or-email").fill_in(with: "foo@bar.baz")
      find("button.forgot-password-reset").click

      reset_password_link = wait_for_reset_password_email(user)
      expect(reset_password_link).to be_present
      visit reset_password_link
      find(".password-reset .btn-primary").click
      find("#new-account-password").fill_in(with: "newsuperpassword")
      find(".change-password-form .btn-primary").click

      expect(page).to have_css(".header-dropdown-toggle.current-user")
    end

    context "for email bounces more than the threshold" do
      let(:incoming_email) { Fabricate(:incoming_email, from_address: user.email) }

      before do
        SiteSetting.wiblio_easy_access_unconfirmed_email_bounce_threshold = 2
        mail = Email::Receiver.new(email(:bounced_email)).mail
        2.times do
          log = Fabricate(:email_log, user: user, to_address: user.email)
          DiscourseEvent.trigger(:email_bounce, mail, incoming_email, log)
        end
      end

      it "suspends the user" do
        expect(user.reload).to be_suspended
      end
    end
  end

  context "for admins" do
    let(:activate_account) { PageObjects::Pages::ActivateAccount.new }

    fab!(:admin)
    fab!(:user)

    before { sign_in(admin) }

    it "hides the resend control when email is disabled" do
      SiteSetting.disable_emails = "yes"
      visit("/admin/users/#{user.id}/#{user.username}")
      expect(page).to have_css(".display-row.username", text: user.username)
      expect(page).to have_no_css(".w-easy-access")
    end

    it "shows email confirmed status and allows to resend the confirmation mail" do
      visit("/admin/users/#{user.id}/#{user.username}")
      within(".w-easy-access") do
        expect(page).to have_text("Email confirmed")
        expect(page).to have_text("No")
        expect(page).to have_css("button", text: "Resend confirmation email")
        click_button("Resend confirmation email")
        expect(page).to have_text("Confirmation email sent!")
      end

      mail = ActionMailer::Base.deliveries.first
      activation_link = mail.body.to_s[%r{/u/activate-account/\S+}]

      using_session(:user_session) do
        sign_in(user)
        visit activation_link
        activate_account.click_activate_account
        expect(page).to have_css(".welcome-banner", text: "Welcome, #{user.username}!")
      end

      visit("/admin/users/#{user.id}/#{user.username}")
      within(".w-easy-access") do
        expect(page).to have_text("Email confirmed")
        expect(page).to have_text("Yes")
        expect(page).to have_no_css("button", text: "Resend confirmation email")
      end
    end
  end
end
