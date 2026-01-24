# 以下の理由により、 after_initialize を利用
#
# 1. ActiveSupport.on_load(:active_job) は、ActiveJob::Base がロードされたタイミングで実行されるため
# 今回のパッチ対象である ActiveJob::QueueAdapters::DelayedJobAdapter::JobWrapper は、
# Active Job 本体がロードされた直後に必ずしも存在するとは限らない
# Rails のキューアダプターは、必要になるまでロードされない（Lazy Load）仕組みになっている
# そのため、:active_job フックの時点では Delayed Job のアダプター関連のクラスがまだ読み込まれていない可能性があり、
# その状態でパッチを当てようとするとエラーになるか、パッチが無視されるリスクがある
#
# 2. Rails.application.config.filter_parameters は、
# 複数の初期化ファイル（config/initializers/filter_parameter_logging.rb など）で設定される可能性があるため
# しかし、ActiveSupport.on_load はフレームワークのロードタイミングで実行されるため、他の初期化ファイルが実行される前である可能性がある
# 一方、after_initialize はすべての初期化プロセス（Initializers）が完了した後に実行されるため、
# フィルタリングするパラメータのリストが完全に確定した状態で安全に利用できる
Rails.application.config.after_initialize do
  # DelayedJob の JobWrapper が存在する場合のみ、パッチを行う
  if defined?(ActiveJob::QueueAdapters::DelayedJobAdapter::JobWrapper)
    # パッチを適用する時点で対象が存在することを保証する
    # if defined?ではエラーにならないため、パッチできていないことを検知できない
    require "active_job/queue_adapters/delayed_job_adapter"

    # パッチ用のモジュールを定義
    module DelayedJobArgumentsFilter
      def display_name
        base_name = "#{job_data["job_class"]} [#{job_data["job_id"]}] from DelayedJob(#{job_data["queue_name"]})"
        return base_name unless log_arguments?

        # config.filter_parameters が確定した状態で利用できる
        filter = ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)

        # どんな型が来ても "args" というキーで包むことで、ParameterFilter の再帰処理に任せる
        filtered_arguments = filter.filter("args" => job_data["arguments"])["args"]

        "#{base_name} with arguments: #{filtered_arguments.inspect}"
      end
    end

    # ターゲットのクラスが確実に存在する状態で、モンキーパッチを行う prepend
    # 対象のクラスの前にモジュールが挿入されるため、クラスに同名メソッドがあったとしても、モジュールのほうが優先して使用される
    ActiveJob::QueueAdapters::DelayedJobAdapter::JobWrapper.prepend(DelayedJobArgumentsFilter)
  end
end