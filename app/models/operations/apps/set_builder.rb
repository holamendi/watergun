class Operations::Apps::SetBuilder < Operations::Action
  include Operations::AppScoped

  attribute :builder, :string

  def self.from(app, **)
    super(app, builder: app.builder, **)
  end

  private

  def run
    execute!(Dokku::Builder::SetCommand.new(app: dokku_app_id, builder:))
  end
end
