defmodule RealTimeMed.Repo do
  use Ecto.Repo,
    otp_app: :real_time_med,
    adapter: Ecto.Adapters.SQLite3
end
