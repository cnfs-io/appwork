# Every example starts with the default pipeline, as a host does after appwork:crm:seed_stages;
# `stage(:won)` is one of its stages by name
module CrmStageHelpers
  def stage(name) = Appwork::Crm::Stage.find_by!(name: name.to_s.titleize)
end

RSpec.configure do |config|
  config.include CrmStageHelpers
  config.before { Appwork::Crm::Stage.seed_defaults! }
end
