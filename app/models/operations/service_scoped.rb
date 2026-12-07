module Operations::ServiceScoped
  extend ActiveSupport::Concern

  included do
    attribute :service_id, :integer
    attribute :dokku_service_id, :string
    attribute :service_type, :string

    validates :service_id, :dokku_service_id, :service_type, presence: true
  end

  class_methods do
    def from(service, **attributes)
      new(service_id: service.id, dokku_service_id: service.dokku_id, service_type: service.service_type, **attributes)
    end
  end

  def service
    @service ||= Service.find(service_id)
  end

  def concurrency_key
    "service/#{dokku_service_id}"
  end
end
