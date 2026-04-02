# frozen_string_literal: true

RSpec.describe "Easy access without immediate email confirmation" do
  let(:activate_account) { PageObjects::Pages::ActivateAccount.new }
  let(:invite_form) { PageObjects::Pages::InviteForm.new }
  let(:login_form) { PageObjects::Pages::Login.new }
  let(:user_menu) { PageObjects::Components::UserMenu.new }
  let(:invite) { Fabricate(:invite, email: nil, email_token: nil) }
  let(:topic) { Fabricate(:topic_with_op, title: "Super cool topic") }

  before do
    Jobs.run_immediately!
    SiteSetting.zlb_easy_access_enabled = true
    TopicInvite.create!(invite: invite, topic: topic)
  end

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

    # TODO: we also need to make sure that users can confirm when logged in,
    # but currently this is not possible yet.
    user_menu.sign_out
    expect(page).to have_css(".login-button")

    # Confirming the account via link from the email
    visit activation_link
    activate_account.click_activate_account

    # User is redirected to topic from invite
    expect(page).to have_css("h1", text: "Super cool topic")
    expect(user.email_confirmed?).to eq(true)
  end
end
