require 'rails_helper'

RSpec.describe "ActiveJob::LogSubscriber filtering", type: :job do
  # ログ出力を検証できるよう、StringIOに差し替える
  let(:log_output) { StringIO.new }
  let(:logger) { ActiveSupport::Logger.new(log_output) }

  around do |example|
    original_logger = ActiveJob::Base.logger
    original_subscriber_logger = ActiveJob::LogSubscriber.logger
    
    ActiveJob::Base.logger = logger
    ActiveJob::LogSubscriber.logger = logger

    example.run
  ensure
    ActiveJob::Base.logger = original_logger
    ActiveJob::LogSubscriber.logger = original_subscriber_logger
  end

  describe "引数のフィルタリング" do
    # 参考：
    # ログの出力タイミングはエンキュー時・実行時などがあるが、ActiveJob::LogSubscriberはどちらのタイミングでも動作する
    # そのため、エンキュー時のログだけ確認できれば、常にフィルタリングされていると判断して良いため、 perform_later だけでテストしている
    it "Stringの場合に、値はそのままであること" do
      MyJob.perform_later("my_data")

      log_output.rewind
      logs = log_output.read

      expect(logs).to include("my_data")
    end

    it "Hashの場合に、tokenキーのみがフィルタリングされていること" do
      MyJob.perform_later({ token: "PII", body: "my_data" })
      
      log_output.rewind
      logs = log_output.read
      
      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "my_data"')
    end

    it "ネストしたHashの場合に、tokenキーのみがフィルタリングされていること" do
      MyJob.perform_later({ test: { token: "secret_123", body: "my_data" } })

      log_output.rewind
      logs = log_output.read

      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "my_data"')
    end

    it "ネストしたHashの場合に、tokenキーが複数ある場合、フィルタリングされ、bodyキーが存在しないこと" do
      MyJob.perform_later({ token: { token: "secret_123", body: "my_data" } })

      log_output.rewind
      logs = log_output.read

      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).not_to include('body: "my_data"')
    end

    it "Arrayの要素がHashの場合に、tokenキーのみがフィルタリングされていること" do
      MyJob.perform_later([{ token: "secret_123", body: "my_data" }])
      
      log_output.rewind
      logs = log_output.read
      
      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "my_data"')
    end

    it "Arrayの要素のHashがネストしている場合に、tokenキーのみがフィルタリングされること" do
      MyJob.perform_later([{ test: { token: "secret_123", body: "public" }}])

      log_output.rewind
      logs = log_output.read

      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "public"')
    end
  end
end
