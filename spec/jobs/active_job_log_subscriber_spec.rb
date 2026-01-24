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
    it "Stringの場合に、値はそのままであること" do
      perform_enqueued_jobs do
        MyJob.perform_later("my_data")
      end

      logs = log_output.string

      expect(logs).to include("Enqueued MyJob")
      expect(logs).to include("Performing MyJob")
      expect(logs).to include("my_data")
    end

    it "Hashの場合に、tokenキーのみがフィルタリングされていること" do
      perform_enqueued_jobs do
        MyJob.perform_later({ token: "PII", body: "my_data" })
      end
      
      logs = log_output.string
      
      expect(logs).to include("Enqueued MyJob")
      expect(logs).to include("Performing MyJob")
      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "my_data"')
    end

    it "ネストしたHashの場合に、tokenキーのみがフィルタリングされていること" do
      perform_enqueued_jobs do
        MyJob.perform_later({ test: { token: "secret_123", body: "my_data" } })
      end

      logs = log_output.string

      expect(logs).to include("Enqueued MyJob")
      expect(logs).to include("Performing MyJob")
      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "my_data"')
    end

    it "ネストしたHashの場合に、tokenキーが複数ある場合、フィルタリングされ、bodyキーが存在しないこと" do
      perform_enqueued_jobs do
        MyJob.perform_later({ token: { token: "secret_123", body: "my_data" } })
      end

      logs = log_output.string

      expect(logs).to include("Enqueued MyJob")
      expect(logs).to include("Performing MyJob")
      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).not_to include('body: "my_data"')
    end

    it "Arrayの要素がHashの場合に、tokenキーのみがフィルタリングされていること" do
      perform_enqueued_jobs do
        MyJob.perform_later([{ token: "secret_123", body: "my_data" }])
      end
      
      logs = log_output.string
      
      expect(logs).to include("Enqueued MyJob")
      expect(logs).to include("Performing MyJob")
      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "my_data"')
    end

    it "Arrayの要素のHashがネストしている場合に、tokenキーのみがフィルタリングされること" do
      perform_enqueued_jobs do
        MyJob.perform_later([{ test: { token: "secret_123", body: "public" }}])
      end

      logs = log_output.string

      expect(logs).to include("Enqueued MyJob")
      expect(logs).to include("Performing MyJob")
      expect(logs).to include('token: "[FILTERED]"')
      expect(logs).to include('body: "public"')
    end
  end
end
