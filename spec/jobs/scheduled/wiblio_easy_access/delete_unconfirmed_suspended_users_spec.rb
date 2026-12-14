# frozen_string_literal: true

RSpec.describe Jobs::WiblioEasyAccess::DeleteUnconfirmedSuspendedUsers do
  subject(:job) { described_class.new }

  let(:member) { Fabricate(:user) }

  before do
    SiteSetting.wiblio_easy_access_enabled = true
    SiteSetting.wiblio_easy_access_delete_unconfirmed_suspended_users_after = 5
    SiteSetting.wiblio_easy_access_unconfirmed_email_bounce_threshold = 1
  end

  def bounce(member)
    mail = Email::Receiver.new(email(:bounced_email)).mail
    incoming = Fabricate(:incoming_email, from_address: member.email)
    log = Fabricate(:email_log, user: member, to_address: member.email)
    DiscourseEvent.trigger(:email_bounce, mail, incoming, log)
    expect(member.reload).to be_suspended
  end

  def check_retained
    freeze_time(6.days.from_now)
    job.execute({})
    expect(User.exists?(member.id)).to be(true)
  end

  it "keeps a manually suspended member after the cutoff with the default settings" do
    member.update!(suspended_at: 6.days.ago, suspended_till: 1.year.from_now)
    expect(member.email_confirmed?).to be(false)
    job.execute({})
    expect(User.exists?(member.id)).to be(true)
  end

  it "leaves bounced users suspended by default" do
    bounce(member)
    check_retained
    expect(member.reload).to be_suspended
  end

  it "does not retroactively mark old suspensions when deletion is enabled" do
    bounce(member)
    SiteSetting.wiblio_easy_access_auto_delete_bounced_users = true
    check_retained
  end

  context "with automatic deletion enabled" do
    before { SiteSetting.wiblio_easy_access_auto_delete_bounced_users = true }

    it "keeps a manual suspension even when the member has previous bounces" do
      member.custom_fields["unconfirmed_email_bounces"] = 4
      member.save_custom_fields
      UserSuspender.new(
        member,
        suspended_till: 1.year.from_now,
        by_user: Fabricate(:admin),
        reason: "Community moderation",
      ).suspend
      check_retained
    end

    it "keeps a new suspension after a bounce suspension was lifted" do
      bounce(member)
      admin = Fabricate(:admin)
      UserSuspender.unsuspend(member, by_user: admin)
      UserSuspender.new(
        member,
        suspended_till: 100.years.from_now,
        by_user: admin,
        reason: "Community moderation",
      ).suspend
      check_retained
    end

    context "after an eligible bounce suspension" do
      before { bounce(member) }

      it "deletes only from the cutoff onwards and accepts a repeated run" do
        cutoff = member.suspended_at + 5.days
        freeze_time(cutoff - 1.second)
        job.execute({})
        expect(User.exists?(member.id)).to be(true)
        freeze_time(cutoff)
        job.execute({})
        expect(User.exists?(member.id)).to be(false)
        job.execute({})
      end

      it "keeps the account if the plugin is disabled" do
        SiteSetting.wiblio_easy_access_enabled = false
        check_retained
      end

      it "keeps the account if automatic deletion is disabled" do
        SiteSetting.wiblio_easy_access_auto_delete_bounced_users = false
        check_retained
      end

      it "keeps the account when mail is disabled" do
        SiteSetting.disable_emails = "yes"
        check_retained
      end

      it "keeps the account after switching to DiscourseConnect" do
        SiteSetting.discourse_connect_url = "https://login.example.com"
        SiteSetting.discourse_connect_secret = SecureRandom.hex(32)
        SiteSetting.enable_discourse_connect = true
        check_retained
      end

      it "keeps a linked account even when the external email differs" do
        Fabricate(:single_sign_on_record, user: member)
        check_retained
      end

      it "keeps staff accounts" do
        member.update!(moderator: true)
        check_retained
      end

      it "keeps accounts with posts and continues processing other members" do
        post = Fabricate(:post, user: member)
        other = Fabricate(:user)
        bounce(other)
        check_retained
        expect(Post.exists?(post.id)).to be(true)
        expect(User.exists?(other.id)).to be(false)
      end

      it "keeps accounts that have since confirmed their address" do
        Fabricate(:email_token, user: member, email: member.email, confirmed: true)
        check_retained
      end

      it "keeps accounts after a moderator lifts the suspension" do
        UserSuspender.unsuspend(member, by_user: Fabricate(:admin))
        check_retained
        expect(member.reload).not_to be_suspended
      end
    end
  end
end
