defmodule RealTimeMed.VitalReadings do
  @moduledoc """
  The VitalReadings context.

  This context is responsible for managing vital readings, including creating new readings and listing recent readings for patients.
  """

  import Ecto.Query

  require Logger

  alias Phoenix.PubSub
  alias RealTimeMed.VitalReadings.VitalReading
  alias RealTimeMed.Repo

  @doc """
  Lists the most recent vital readings for a given patient, ordered by recorded_at descending.

  Optionally accepts a :limit option to specify how many readings to return (default is 100).
  """
  @spec list_vital_readings_for_patient(integer(), keyword()) :: [VitalReading.t()]
  def list_vital_readings_for_patient(patient_id, opts \\ []) do
    from(v in VitalReading,
      where: v.patient_id == ^patient_id,
      order_by: [desc: v.recorded_at],
      limit: ^(opts[:limit] || 100)
    )
    |> Repo.all()
  end

  @doc """
  Creates a new vital reading with the given attributes.
  """
  @spec create_vital_reading(map()) ::
          {:ok, VitalReading.t()} | {:error, Ecto.Changeset.t(VitalReading.t())}
  def create_vital_reading(attrs) do
    %VitalReading{}
    |> VitalReading.changeset(attrs)
    |> Repo.insert()
    |> case do
      {:ok, vital_reading} ->
        PubSub.broadcast(
          RealTimeMed.PubSub,
          patient_topic(vital_reading.patient_id),
          {:vital_reading_created, vital_reading}
        )

        {:ok, vital_reading}

      error ->
        Logger.error("Failed to create vital reading", error: inspect(error))
        error
    end
  end

  @spec patient_topic(integer()) :: String.t()
  def patient_topic(patient_id), do: "vitals:patient-#{patient_id}"
end
