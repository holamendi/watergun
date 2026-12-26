class HomesController < ApplicationController
  def show
    @overview = App::Overview.new(Current.server.apps) if Current.server
  end
end
