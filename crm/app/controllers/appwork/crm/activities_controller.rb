module Appwork
  module Crm
    # Activity is logged from the screen of what it is about (a lead, contact, company or deal)
    # and lands back there
    class ActivitiesController < ApplicationController
      partitia_rate_limit :appwork_crm_create, only: :create

      def create
        attrs = params.expect(activity: %i[subject_type subject_id kind body])
        subject = subject_for(attrs[:subject_type], attrs[:subject_id])
        activity = Activity.new(subject: subject, kind: attrs[:kind], body: attrs[:body], author: current_owner)

        if activity.save
          redirect_to subject, notice: t("appwork_crm.flash.logged"), status: :see_other
        else
          redirect_to subject, alert: activity.errors.full_messages.to_sentence, status: :see_other
        end
      end

      def destroy
        activity = Activity.find(params[:id])
        destroy_record(activity, to: activity.subject, back: activity.subject, notice: t("appwork_crm.flash.activity_deleted"))
      end

      private

      # Only crm's own records: the type is checked against Activity::SUBJECT_TYPES, never
      # constantized as given
      def subject_for(type, id)
        raise ActiveRecord::RecordNotFound unless Activity::SUBJECT_TYPES.include?(type)

        type.constantize.find(id)
      end
    end
  end
end
