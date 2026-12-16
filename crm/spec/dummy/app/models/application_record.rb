class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  # A multi-tenant host in the tenanted run (APPWORK_TENANTED=1, config/application.rb)
  tenanted "tenant" if ENV["APPWORK_TENANTED"].present?
end
