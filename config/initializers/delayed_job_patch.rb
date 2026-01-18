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