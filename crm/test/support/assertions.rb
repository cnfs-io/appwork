module CrmAssertions
  # The record's attributes (any readers) equal these: assert_attributes(lead, status: "open")
  def assert_attributes(object, expected, message = nil)
    assert_equal expected, expected.keys.to_h { |name| [ name, object.public_send(name) ] }, message
  end

  # The same elements, in any order
  def assert_same_elements(expected, actual, message = nil)
    assert_equal expected.to_a.tally, actual.to_a.tally, message
  end

  # The crm.* events (Rails.event) reported while the block runs, in order, as [name, payload]:
  # for what assert_event_reported can't say (the order, exactly these and no others)
  def crm_events
    recorder = CrmEventRecorder.new([])
    Rails.event.subscribe(recorder) { |event| event[:name].start_with?("crm.") }
    yield
    recorder.heard
  ensure
    Rails.event.unsubscribe(recorder)
  end

  CrmEventRecorder = Struct.new(:heard) do
    def emit(event) = heard << [ event[:name], event[:payload] ]
  end
end
