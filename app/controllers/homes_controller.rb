class HomesController < ApplicationController
  def show
    @projects = helpers.navigation_projects.partition(&:failing?).flatten
  end
end
