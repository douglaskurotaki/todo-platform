class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # 👇 Devise + Turbo fix
  class TurboFailureApp < Devise::FailureApp
    def respond
      if request_format == :turbo_stream
        redirect
      else
        super
      end
    end
  end

  Devise.setup do |config|
    config.navigational_formats = [ "*/*", :html, :turbo_stream ]
    config.warden do |manager|
      manager.failure_app = TurboFailureApp
    end
  end
end
