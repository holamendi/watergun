class Operations::Apps::UpdateEnv < Operations::Action
  include Operations::AppScoped

  attribute :set, Operations::JsonType.new, default: -> { {} }
  attribute :unset, Operations::JsonType.new, default: -> { [] }
  attribute :restart, :boolean, default: false

  validates :restart, inclusion: {in: [true, false]}

  def displayed_attributes
    attributes.merge("set" => set.transform_values { "[FILTERED]" })
  end

  private

  def run
    set_dokku_app_config! if set.present?
    unset_dokku_app_config! if unset.present?
    schedule_pull_env!
    schedule_restart! if restart
  end

  def set_dokku_app_config!
    execute!(Dokku::Config::SetCommand.new(app: dokku_app_id, env: set))
  end

  def unset_dokku_app_config!
    execute!(Dokku::Config::UnsetCommand.new(app: dokku_app_id, variable_names: unset))
  end

  def schedule_pull_env!
    Operations::Apps::PullEnv.run_later!(server, app)
  end

  def schedule_restart!
    Operations::Apps::Restart.run_later!(server, app)
  end
end
