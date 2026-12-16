# `stage(:won)` is one of the default pipeline's stages by name (test_helper seeds it)
module CrmStageHelpers
  def stage(name) = Appwork::Crm::Stage.find_by!(name: name.to_s.titleize)
end
