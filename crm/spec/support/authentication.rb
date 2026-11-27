# Test helper for the dummy's fake auth: "become" a person by posting its GlobalID to the
# host session route, exactly as the switcher does.
module AuthenticationHelpers
  def sign_in(person)
    post "/session", params: { gid: person.to_gid.to_s }
  end
end

# The mode for one example: `with_mode("individual") { ... }` (ENV, as an app would set it)
module CrmModeHelpers
  def with_mode(mode)
    ENV["APPWORK_CRM_MODE"] = mode
    Appwork::Crm::Config.reset_instance!
    yield
  ensure
    ENV.delete("APPWORK_CRM_MODE")
    Appwork::Crm::Config.reset_instance!
  end
end

RSpec.configure do |config|
  config.include AuthenticationHelpers, type: :request
  config.include CrmModeHelpers
end
