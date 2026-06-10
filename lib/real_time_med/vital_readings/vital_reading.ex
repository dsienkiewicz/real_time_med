defmodule RealTimeMed.VitalReadings.VitalReading do
  use Ecto.Schema
  import Ecto.Changeset

  schema "vital_readings" do
    field :patient_id, :integer
    field :heart_rate, :integer
    field :spo2, :integer
    field :recorded_at, :utc_datetime_usec

    timestamps(type: :utc_datetime_usec)
  end

  def changeset(%__MODULE__{} = vital_reading, attrs) do
    vital_reading
    |> cast(attrs, [:patient_id, :heart_rate, :spo2, :recorded_at])
    |> validate_required([:patient_id, :heart_rate, :spo2, :recorded_at])
    |> validate_number(:heart_rate, greater_than: 0)
    |> validate_number(:spo2, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
  end
end
