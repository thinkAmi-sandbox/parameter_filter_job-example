require "test_helper"

class MyJobTest < ActiveJob::TestCase
  test "should perform MyJob and puts token hash" do
    token = "test_token_for_job"
    payload = { "token" => token }
    assert_output(/MyJob received payload: #{payload}/) do
      MyJob.perform_now(payload)
    end
  end
end
