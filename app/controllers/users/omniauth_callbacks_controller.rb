class Users::OmniauthCallbacksController < Devise::OmniauthCallbacksController
  def keycloak
    auth = request.env["omniauth.auth"]
    @user = User.find_or_create_by(email: auth.info.email) do |user|
      user.name = auth.info.name
      user.password = Devise.friendly_token[0, 20]
    end

    if @user.persisted?
      sign_in_and_redirect @user, event: :authentication
      flash[:notice] = "Successfully authenticated from Keycloak account."
    else
      redirect_to new_user_registration_url, alert: "Failed to authenticate via Keycloak."
    end
  end

  def failure
    redirect_to root_path, alert: "Authentication failed."
  end
end
