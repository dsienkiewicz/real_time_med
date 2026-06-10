defmodule RealTimeMedWeb.PatientLive do
  use RealTimeMedWeb, :live_view

  alias RealTimeMed.VitalReadings
  alias RealTimeMed.VitalReadings.VitalReading

  embed_templates "patient_live_html/*"

  @history_limit 20

  @impl Phoenix.LiveView
  def mount(%{"id" => patient_id_param}, _session, socket) do
    case Integer.parse(patient_id_param) do
      {patient_id, ""} ->
        readings = VitalReadings.list_vital_readings_for_patient(patient_id, limit: @history_limit)

        if connected?(socket) do
          Phoenix.PubSub.subscribe(RealTimeMed.PubSub, VitalReadings.patient_topic(patient_id))
        end

        {:ok,
         socket
         |> assign(:page_title, "Patient #{patient_id} Vitals")
         |> assign_readings(patient_id, readings)}

      _ ->
        {:ok,
         socket
         |> put_flash(:error, "Invalid patient ID.")
         |> redirect(to: ~p"/")}
    end
  end

  @impl Phoenix.LiveView
  def render(assigns) do
    ~H"""
      <div class="min-h-screen bg-base-200 px-4 py-8 sm:px-6 lg:px-8">
        <div class="mx-auto flex max-w-5xl flex-col gap-6">
          <section class="card border border-base-300 bg-base-100 shadow-sm">
            <div class="card-body gap-6">
              <div class="flex flex-col gap-2 sm:flex-row sm:items-end sm:justify-between">
                <div>
                  <p class="text-sm font-semibold uppercase tracking-[0.2em] text-primary">Live Data</p>
                  <h1 class="text-3xl font-semibold tracking-tight">Patient {@patient_id}</h1>
                </div>
                <p class="text-sm text-base-content/70">
                  Updated at {format_timestamp(@latest_reading && @latest_reading.recorded_at)}
                </p>
              </div>

              <div class="grid gap-4 md:grid-cols-2">
                <div class="rounded-box bg-error/10 p-5">
                  <p class="text-sm font-medium uppercase tracking-wide text-base-content/70">Heart Rate</p>
                  <div class="mt-3 flex items-end gap-2">
                    <span class="text-5xl font-semibold text-error">
                      {@latest_reading && @latest_reading.heart_rate || "--"}
                    </span>
                    <span class="pb-1 text-base text-base-content/60">bpm</span>
                  </div>
                </div>

                <div class="rounded-box bg-info/10 p-5">
                  <p class="text-sm font-medium uppercase tracking-wide text-base-content/70">SpO2</p>
                  <div class="mt-3 flex items-end gap-2">
                    <span class="text-5xl font-semibold text-info">
                      {@latest_reading && @latest_reading.spo2 || "--"}
                    </span>
                    <span class="pb-1 text-base text-base-content/60">%</span>
                  </div>
                </div>
              </div>
            </div>
          </section>

          <section class="card border border-base-300 bg-base-100 shadow-sm">
            <div class="card-body gap-4">
              <div>
                <p class="text-sm font-semibold uppercase tracking-[0.2em] text-primary">
                  Recent History
                </p>
                <h2 class="text-2xl font-semibold tracking-tight">Last 19 readings</h2>
              </div>

              <div :if={@recent_history == []} class="rounded-box border border-dashed border-base-300 p-6 text-base-content/70">
                Waiting for historical readings.
              </div>

              <div :if={@recent_history != []} class="overflow-hidden rounded-box border border-base-300">
                <div class="grid grid-cols-[minmax(0,2fr)_minmax(0,1fr)_minmax(0,1fr)] gap-4 border-b border-base-300 bg-base-200 px-4 py-3 text-sm font-semibold text-base-content/70">
                  <span>Recorded At</span>
                  <span>Heart Rate</span>
                  <span>SpO2</span>
                </div>

                <div id="recent-history" class="divide-y divide-base-300">
                  <div
                    :for={reading <- @recent_history}
                    id={"reading-#{reading.id || reading.recorded_at}"}
                    class="grid grid-cols-[minmax(0,2fr)_minmax(0,1fr)_minmax(0,1fr)] gap-4 px-4 py-3 text-sm sm:text-base"
                  >
                    <span>{format_timestamp(reading.recorded_at)}</span>
                    <span>{reading.heart_rate} bpm</span>
                    <span>{reading.spo2}%</span>
                  </div>
                </div>
              </div>
            </div>
          </section>
        </div>
      </div>
    """
  end

  @impl Phoenix.LiveView
  def handle_info({:vital_reading_created, %VitalReading{} = vital_reading}, socket) do
    readings = [vital_reading | socket.assigns.readings] |> Enum.take(@history_limit)

    {:noreply, assign_readings(socket, socket.assigns.patient_id, readings)}
  end

  defp assign_readings(socket, patient_id, readings) do
    {latest_reading, recent_history} = split_readings(readings)

    socket
    |> assign(:patient_id, patient_id)
    |> assign(:readings, readings)
    |> assign(:latest_reading, latest_reading)
    |> assign(:recent_history, recent_history)
  end

  defp split_readings([latest_reading | recent_history]), do: {latest_reading, recent_history}
  defp split_readings([]), do: {nil, []}

  def format_timestamp(nil), do: "--"

  def format_timestamp(%DateTime{} = recorded_at) do
    Calendar.strftime(recorded_at, "%Y-%m-%d %H:%M:%S UTC")
  end
end
