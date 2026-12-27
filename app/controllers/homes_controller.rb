class HomesController < ApplicationController
  def show
    # Projects with a failure first; the sidebar keeps them by name.
    @projects = helpers.navigation_projects.partition(&:failing?).flatten
  end
end
