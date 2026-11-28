# Fake auth for the dummy: "become" any Person by storing its GlobalID in the session. This
# lives in the host, never in the engine.
class SessionController < ApplicationController
  def update
    person = GlobalID::Locator.locate(params[:gid])
    session[:current_user_gid] = person&.to_gid&.to_s
    redirect_back fallback_location: appwork_gtd.root_path
  end
end
