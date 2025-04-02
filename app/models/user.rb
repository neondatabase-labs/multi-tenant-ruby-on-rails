class User < ApplicationRecord
  include MultiTenant

  # Defines the user branch ID. If unset, just uses the default branch. Useful for development.
  self.base_branch_id = ENV['USER_BASE_BRANCH_ID']

  # Defines the database name for the base schema.
  self.database_name = ENV['USER_DATABASE_NAME']

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
      :recoverable, :rememberable, :validatable
end