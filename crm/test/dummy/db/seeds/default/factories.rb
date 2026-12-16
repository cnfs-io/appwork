# Bulk data on crm's published factories (lib/appwork/crm/factories): enquiries from the
# website, up to 8 that Yann owns (Sofia is one); a second load makes none
top_up :appwork_crm_lead, 8, source: "website", owner: label(:yann)
