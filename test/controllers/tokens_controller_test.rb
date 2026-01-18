require "test_helper"

class TokensControllerTest < ActionDispatch::IntegrationTest
  test "should create token and enqueue MyJob" do
    assert_enqueued_with(job: MyJob, args: [{ token: 'test_token' }]) do
      post tokens_url, params: { token: 'test_token' }
    end
    assert_response :success
  end
end
