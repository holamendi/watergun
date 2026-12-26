class Server < ApplicationRecord
  DOKKU_BUILDERS = {
    "herokuish" => "Heroku Buildpacks",
    "dockerfile" => "Dockerfile",
    "nixpacks" => "Nixpacks"
  }

  belongs_to :account

  has_one :ssh_key, dependent: :destroy

  has_many :apps, dependent: :destroy
  has_many :checks, class_name: "ServerCheck", dependent: :delete_all
  has_one :latest_check, -> { recent(:timestamp) }, class_name: "ServerCheck"
  has_many :containers, dependent: :destroy
  has_many :operations, dependent: :destroy
  has_many :projects, dependent: :destroy
  has_many :services, dependent: :destroy

  enum :status, Enum[:pending, :active, :deleted, :error], default: :pending
  enum :cpu_type, Enum[:x86, :arm64], default: :x86

  after_create :create_ssh_key!

  def available_dokku_builders
    return DOKKU_BUILDERS unless arm64?

    DOKKU_BUILDERS.except("herokuish")
  end

  def ssh_session(&)
    connection_attempts = 0

    begin
      Ssh::Session.new(
        host: public_ip,
        user: SshKey::USER,
        private_key: ssh_key.private_key,
        port: ssh_port
      ).connect(&)
    rescue Net::SSH::ConnectionTimeout
      connection_attempts += 1
      retry if connection_attempts < 4
      raise
    end
  end

  def execute_ssh_commands(commands)
    return if commands.blank?

    ssh_session do |ssh|
      Array(commands).each { ssh.execute(it) }
    end
  end
end
