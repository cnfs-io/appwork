module Appwork
  module Crm
    class ApplicationRecord < ActiveRecord::Base
      self.abstract_class = true
    end
  end
end
