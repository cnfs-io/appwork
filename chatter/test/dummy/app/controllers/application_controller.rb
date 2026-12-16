class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # The host's job: who is signed in. Fake auth for the dummy (the switcher stores a
  # participant's GlobalID in the session); partitia-support's actor
  # (Partitia::Support.current_actor) reads current_user by default, as it reads partitia-iam's in a real app.
  def current_user
    gid = session[:current_participant_gid]
    GlobalID::Locator.locate(gid) if gid
  end
  helper_method :current_user
end
