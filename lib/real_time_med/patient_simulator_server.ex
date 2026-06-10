defmodule RealTimeMed.PatientSimulatorServer do
  use GenServer

  require Logger

  alias RealTimeMed.VitalReadings

  @tick_interval 1000
  @patient_id 123
  @initial_heart_rate 72
  @initial_spo2 98

  def start_link(opts) do
    GenServer.start_link(__MODULE__, %{}, name: opts[:name] || __MODULE__)
  end

  @impl GenServer
  def init(state) do
    state =
      Map.merge(state, %{
        patient_id: @patient_id,
        heart_rate: @initial_heart_rate,
        spo2: @initial_spo2
      })

    schedule_tick()
    {:ok, state}
  end

  @impl GenServer
  def handle_info(:tick, state) do
    next_state = simulate_vital_reading(state)
    schedule_tick()
    {:noreply, next_state}
  end

  defp schedule_tick do
    Process.send_after(self(), :tick, @tick_interval)
  end

  defp simulate_vital_reading(state) do
    vital_reading = %{
      patient_id: state.patient_id,
      heart_rate: jitter(state.heart_rate, -3..3, 55..110),
      spo2: jitter(state.spo2, -1..1, 90..100),
      recorded_at: DateTime.utc_now()
    }

    case VitalReadings.create_vital_reading(vital_reading) do
      {:ok, _reading} ->
        %{state | heart_rate: vital_reading.heart_rate, spo2: vital_reading.spo2}

      {:error, _changeset} ->
        state
    end
  end

  defp jitter(current_value, delta_range, bounds) do
    current_value
    |> Kernel.+(Enum.random(delta_range))
    |> clamp(bounds)
  end

  defp clamp(value, min..max//_), do: min(max(value, min), max)
end
