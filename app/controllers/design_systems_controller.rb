# The components page, in development and test only.
class DesignSystemsController < ApplicationController
  def show
    @form = App::CreateApp.new(repo: "example/stroe", branch: "main", webhook_deploy: true)
    @form.errors.add(:repo, "does not exist")
  end
end
