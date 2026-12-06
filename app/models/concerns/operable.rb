module Operable
  extend ActiveSupport::Concern

  included do
    has_many :operations, as: :target, dependent: :nullify
    has_one :operation, -> { recent }, as: :target, dependent: :destroy
  end
end
