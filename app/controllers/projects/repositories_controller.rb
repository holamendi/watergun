# The repositories Watergun may deploy, fetched from GitHub after the page is up.
class Projects::RepositoriesController < Projects::BaseController
  LIMIT = 7

  def index
    connected = @project.apps.kept.joins(:github_repo).pluck("github_repos.repo")
    @repositories = Current.account.github_installation.repositories
      .reject { connected.include?(it.full_name) }
      .first(LIMIT)
  rescue Octokit::Error, Faraday::Error, OpenSSL::PKey::PKeyError => error
    Rails.logger.warn("Listing repositories failed: #{error.message}")
    @repositories = nil
  end
end
