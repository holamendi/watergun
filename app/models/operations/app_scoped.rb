module Operations::AppScoped
  extend ActiveSupport::Concern

  included do
    attribute :app_id, :integer
    attribute :dokku_app_id, :string

    validates :app_id, :dokku_app_id, presence: true
  end

  class_methods do
    def from(app, **attributes)
      new(app_id: app.id, dokku_app_id: app.dokku_id, **attributes)
    end
  end

  def app
    @app ||= App.find(app_id)
  end

  def concurrency_key
    "app/#{dokku_app_id}"
  end
end
