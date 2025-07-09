class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :omniauthable, omniauth_providers: [ :keycloak ]

  def self.from_omniauth(auth)
    user = User.find_or_initialize_by(email: auth.info.email)
    user.name = auth.info.name
    user.save! if user.new_record?

    user
  end
end
