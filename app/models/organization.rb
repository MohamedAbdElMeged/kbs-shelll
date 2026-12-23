class Organization < ApplicationRecord
  has_many :problem_types, dependent: :destroy
  has_many :facts, dependent: :destroy
  has_many :documents, dependent: :destroy

  validates :name, presence: true, uniqueness: true
end
