require "rails_helper"

describe ApplicationHelper, :type => :helper do
  describe "gravatar" do
    it "uses a default image if the player doesn't have an email address" do
      player = FactoryBot.build(:player, email: "", name: "test")
      digest = Digest::MD5.hexdigest(player.name)

      helper.gravatar_url(player).should == "https://robohash.org/#{digest}?size=32x32"
    end

    it "uses the player's gravatar url if he/she has an email address" do
      player = FactoryBot.build(:player, email: "test@example.com")
      digest = Digest::MD5.hexdigest(player.email)

      helper.gravatar_url(player).should == "https://robohash.org/#{digest}?gravatar=hashed&size=32x32"
    end

    it "can take a custom size" do
      player = FactoryBot.build(:player, email: "test@example.com")
      digest = Digest::MD5.hexdigest(player.email)

      helper.gravatar_url(player, size: 64).should == "https://robohash.org/#{digest}?gravatar=hashed&size=64x64"
    end
  end
end
