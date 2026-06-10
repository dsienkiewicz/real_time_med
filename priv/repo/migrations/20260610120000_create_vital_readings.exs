defmodule RealTimeMed.Repo.Migrations.CreateVitalReadings do
  use Ecto.Migration

  def change do
    create table(:vital_readings) do
      add :patient_id, :integer, null: false
      add :heart_rate, :integer, null: false
      add :spo2, :integer, null: false
      add :recorded_at, :utc_datetime_usec, null: false

      timestamps(type: :utc_datetime_usec)
    end

    create index(:vital_readings, [:patient_id, :recorded_at])
    create index(:vital_readings, [:recorded_at])
  end
end
