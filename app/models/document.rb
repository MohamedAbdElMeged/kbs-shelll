class Document < ApplicationRecord
  belongs_to :organization
  has_one_attached :file
  has_many :rules, dependent: :nullify
  has_many :facts, dependent: :nullify

  STATUSES = %w[processed failed].freeze
  validates :status, inclusion: { in: STATUSES }
end
