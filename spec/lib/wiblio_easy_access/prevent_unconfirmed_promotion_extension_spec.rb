# frozen_string_literal: true

require "promotion"

RSpec.describe WiblioEasyAccess::PreventUnconfirmedPromotionExtension do
  let(:promotion) { Promotion.new(user) }

  let(:enabled) { true }

  before { SiteSetting.wiblio_easy_access_enabled = enabled }

  shared_context "with user TL1 requisites" do
    before do
      stat = user.user_stat
      stat.topics_entered = SiteSetting.tl1_requires_topics_entered
      stat.posts_read_count = SiteSetting.tl1_requires_read_posts
      stat.time_read = SiteSetting.tl1_requires_time_spent_mins * 60
    end
  end

  shared_context "with user TL2 requisites" do
    before do
      SiteSetting.tl2_requires_topic_reply_count = 3
      stat = user.user_stat
      stat.topics_entered = SiteSetting.tl2_requires_topics_entered
      stat.posts_read_count = SiteSetting.tl2_requires_read_posts
      stat.time_read = SiteSetting.tl2_requires_time_spent_mins * 60
      stat.days_visited = SiteSetting.tl2_requires_days_visited * 60
      stat.likes_received = SiteSetting.tl2_requires_likes_received
      stat.likes_given = SiteSetting.tl2_requires_likes_given
      SiteSetting.tl2_requires_topic_reply_count.times do |_|
        topic = Fabricate(:topic)
        _reply = Fabricate(:post, topic: topic, user: user, post_number: 2)
      end
    end
  end

  describe "#review" do
    subject(:result) { promotion.review }

    shared_examples "does not change trust level" do
      it "returns false and does not change trust level" do
        expect(result).to eq(false)
        expect(user.trust_level).to eq(TrustLevel[0])
      end
    end

    shared_examples "change trust level" do |level|
      it "returns true and changes trust level" do
        expect(result).to eq(true)
        expect(user.trust_level).to eq(TrustLevel[level])
      end
    end

    context "with a nil user" do
      let(:user) { nil }

      it "doesn't raise an error" do
        expect { result }.not_to raise_error
      end
    end

    context "with an unconfirmed user" do
      fab!(:user) { Fabricate(:user, trust_level: TrustLevel[0], created_at: 2.days.ago) }
      context "when user has done nothing" do
        include_examples "does not change trust level"
      end

      context "when user has done the requisite things for TL1" do
        include_context "with user TL1 requisites"
        include_examples "does not change trust level"
      end

      context "when login is managed by DiscourseConnect" do
        before do
          SiteSetting.discourse_connect_url = "https://login.example.com"
          SiteSetting.discourse_connect_secret = SecureRandom.hex(32)
          SiteSetting.enable_discourse_connect = true
        end

        include_context "with user TL1 requisites"
        include_examples "change trust level", 1
      end

      context "when the plugin is disabled" do
        let(:enabled) { false }

        include_examples "change trust level", 1
        include_context "with user TL1 requisites"
      end
    end

    context "with a confirmed T0 user" do
      fab!(:user) { Fabricate(:user, trust_level: TrustLevel[0], created_at: 2.days.ago) }
      fab!(:email_token) { Fabricate(:email_token, user: user, confirmed: true) }

      context "when user has done nothing" do
        include_examples "does not change trust level"
      end

      context "when user has done the requisite things for TL1" do
        include_context "with user TL1 requisites"
        include_examples "change trust level", 1
      end
    end

    context "with a confirmed T1 user" do
      fab!(:user) { Fabricate(:user, trust_level: TrustLevel[1], created_at: 2.days.ago) }
      fab!(:email_token) { Fabricate(:email_token, user: user, confirmed: true) }

      include_context "with user TL2 requisites"
      include_examples "change trust level", 2
    end
  end

  describe "recalculate" do
    context "for a new user" do
      fab!(:user) { Fabricate(:user, trust_level: TrustLevel[0], created_at: 2.days.ago) }
      it "respects default trust level" do
        SiteSetting.default_trust_level = 2
        Promotion.recalculate(user)
        expect(user.trust_level).to eq(2)
      end
    end

    context "for a new user with prerequisites for T1 & T2" do
      fab!(:user) { Fabricate(:user, trust_level: TrustLevel[0], created_at: 2.days.ago) }
      include_context "with user TL1 requisites"
      include_context "with user TL2 requisites"

      it "preserves core promotion when mail is disabled" do
        SiteSetting.disable_emails = "yes"
        Promotion.recalculate(user)
        expect(user.reload.trust_level).to eq(2)
      end

      it "does not promote the user" do
        Promotion.recalculate(user)
        expect(user.trust_level).to eq(0)
      end

      context "when the plugin is disabled" do
        let(:enabled) { false }

        include_context "with user TL1 requisites"
        include_context "with user TL2 requisites"

        it "promotes the user to the right level" do
          Promotion.recalculate(user)
          expect(user.trust_level).to eq(2)
        end
      end
    end

    context "for a confirmed user with prerequisites for T1 & T2" do
      fab!(:user) { Fabricate(:user, trust_level: TrustLevel[0], created_at: 2.days.ago) }
      fab!(:email_token) { Fabricate(:email_token, user: user, confirmed: true) }
      include_context "with user TL1 requisites"
      include_context "with user TL2 requisites"

      it "promotes the user to the right level" do
        Promotion.recalculate(user)
        expect(user.trust_level).to eq(2)
      end
    end
  end
end
