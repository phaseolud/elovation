require "rails_helper"

describe DashboardController, :type => :controller do
  describe "index" do
    it "displays all players and games" do
      player = FactoryBot.create(:player)
      game = FactoryBot.create(:game)

      get :index

      expect(assigns(:players)).to include(player)
      expect(assigns(:games)).to include(game)
    end
  end
end
