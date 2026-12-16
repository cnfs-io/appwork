# RSpec's allow_any_instance_of: every instance of klass runs replacement for name, for the
# block's duration
module AnyInstanceStub
  def stub_any_instance(klass, name, replacement)
    original = klass.instance_method(name) if klass.method_defined?(name, false) || klass.private_method_defined?(name, false)
    klass.define_method(name, &replacement)
    yield
  ensure
    original ? klass.define_method(name, original) : klass.remove_method(name)
  end
end

ActiveSupport.on_load(:active_support_test_case) { include AnyInstanceStub }
