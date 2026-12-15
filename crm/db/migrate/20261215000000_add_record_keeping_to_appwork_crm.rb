# Who made and last changed each record: Appwork::Crm::Recorded
class AddRecordKeepingToAppworkCrm < ActiveRecord::Migration[8.1]
  TABLES = %i[appwork_crm_leads appwork_crm_contacts appwork_crm_companies appwork_crm_deals].freeze

  def change
    TABLES.each do |table|
      add_reference table, :creator, polymorphic: true
      add_reference table, :updater, polymorphic: true
    end
  end
end
