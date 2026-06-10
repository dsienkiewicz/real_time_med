defmodule RealTimeMedWeb.PatientLiveTest do
  use RealTimeMedWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias RealTimeMed.VitalReadings

  test "mount renders latest reading and recent history", %{conn: conn} do
    patient_id = 123
    base_time = ~U[2026-06-10 12:00:00Z]

    readings =
      for minute <- 0..20 do
        create_vital_reading!(%{
          patient_id: patient_id,
          heart_rate: 70 + minute,
          spo2: 98 - rem(minute, 3),
          recorded_at: DateTime.add(base_time, minute, :minute)
        })
      end

    latest_reading = List.last(readings)
    history_reading = Enum.at(Enum.reverse(readings), 1)
    excluded_reading = hd(readings)

    {:ok, _view, html} = live(conn, ~p"/patients/#{patient_id}")

    assert html =~ "Live Data"
    assert html =~ "Recent History"
    assert html =~ Integer.to_string(latest_reading.heart_rate)
    assert html =~ Integer.to_string(latest_reading.spo2)
    assert html =~ format_timestamp(history_reading.recorded_at)
    refute html =~ format_timestamp(excluded_reading.recorded_at)
  end

  test "receives live updates over PubSub", %{conn: conn} do
    patient_id = 123
    recorded_at = ~U[2026-06-10 13:00:00Z]
    previous_reading =
      create_vital_reading!(%{
        patient_id: patient_id,
        heart_rate: 75,
        spo2: 98,
        recorded_at: DateTime.add(recorded_at, -60, :second)
      })

    {:ok, view, _html} = live(conn, ~p"/patients/#{patient_id}")

    new_reading = %RealTimeMed.VitalReadings.VitalReading{
      id: 999_999,
      patient_id: patient_id,
      heart_rate: 88,
      spo2: 95,
      recorded_at: recorded_at
    }

    Phoenix.PubSub.broadcast(
      RealTimeMed.PubSub,
      VitalReadings.patient_topic(patient_id),
      {:vital_reading_created, new_reading}
    )

    html = render(view)

    assert html =~ "88"
    assert html =~ "95"
    assert html =~ format_timestamp(previous_reading.recorded_at)
  end

  test "invalid patient id redirects to the home page", %{conn: conn} do
    assert {:error,
            {:redirect,
             %{flash: %{"error" => "Invalid patient ID."}, to: "/"}}} =
             live(conn, ~p"/patients/not-an-integer")
  end

  defp create_vital_reading!(attrs) do
    {:ok, reading} = VitalReadings.create_vital_reading(attrs)
    reading
  end

  defp format_timestamp(%DateTime{} = recorded_at) do
    Calendar.strftime(recorded_at, "%Y-%m-%d %H:%M:%S UTC")
  end
end
