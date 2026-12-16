# The crm.* events (Rails.event) reported while the block runs, as [name, payload]
module CrmEvents
  Recorder = Struct.new(:heard) do
    def emit(event) = heard << [ event[:name], event[:payload] ]
  end

  def events
    recorder = Recorder.new([])
    Rails.event.subscribe(recorder) { |event| event[:name].start_with?("crm.") }
    yield
    recorder.heard
  ensure
    Rails.event.unsubscribe(recorder)
  end
end

RSpec.configure { |config| config.include CrmEvents }
