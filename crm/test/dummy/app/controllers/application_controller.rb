class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # The host's job: who is signed in. Fake auth for the dummy (the switcher stores a person's
  # GlobalID in the session); partitia-support's actor (Partitia::Support.current_actor)
  # reads current_user by default, as it reads partitia-iam's in a real app.
  def current_user
    gid = session[:current_user_gid]
    return GlobalID::Locator.locate(gid) if gid

    # Development only: DUMMY_USER=Yann signs in as that person (headless screenshots, curl)
    Person.find_by(name: ENV["DUMMY_USER"]) if Rails.env.development? && ENV["DUMMY_USER"]
  end
  helper_method :current_user
end
