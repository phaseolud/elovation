class DashboardController < ApplicationController
  def index
    @players = Player.all.sort_by(&:name)
    @games = Game.all
  end

  def show
    index
    render :index
  end
end
