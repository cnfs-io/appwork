# Test helper for the dummy's fake auth: "become" a person by posting its GlobalID to the
# host session route, exactly as the switcher does.
module AuthenticationHelpers
  def sign_in(person)
    post "/session", params: { gid: person.to_gid.to_s }
  end
end

RSpec.configure do |config|
  config.include AuthenticationHelpers, type: :request
end
