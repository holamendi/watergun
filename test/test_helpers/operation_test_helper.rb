module OperationTestHelper
  def assert_operation_scheduled(klass, server:, target:, payload: nil)
    operation = Operation.find_by(slug: klass.slug, account: server.account, server:, target:)
    assert operation
    return unless payload.present?

    payload.each do |key, value|
      assert_equal value, operation.action.public_send(key)
    end
  end
end
