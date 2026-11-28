class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :rememberable, :two_factor_authenticatable
  enum :role, { member: 0, manager: 1, admin: 2 }
  validates :role, inclusion: { in: User.roles.keys }
end
