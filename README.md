# Workout Steps for Garmin Edge 850

A full-page Connect IQ data field for structured cycling workouts. The Edge runs
the synced workout and records your ride. This adds a page to the activity
profile; it does not replace Garmin's workout screen.

## Install and ride

1. Build `WorkoutSteps.prg` below. Connect the Edge 850 over USB, copy the PRG
   to `GARMIN\APPS` on the device and safely disconnect it.
2. In the cycling activity profile, add a data screen with **one field**.
   Select **Connect IQ > Workout Steps** for that field.
3. Start a synced workout using the Edge's **Training > Workouts** menu and
   switch to the new page. Outside a workout it shows **No active workout**.

The gauge shows current watts or heart rate against the step's target. AVG and
MAX use valid readings collected in this step while the timer is running.
Missing readings show `--`; zero watts counts. The red trace is measured effort,
the colored bands show targets and the vertical line marks now. Tap the chart
to switch between roughly five minutes and one minute of history. The orange
bar fills as the step advances. The row below shows the next duration and
target. TIME is the ride timer; DISTANCE uses the Edge's distance units.

Tap **Notes >** when available. Use **Prev**, **Next** and **Close** to read
current and upcoming step notes. A step change returns to the gauge. Garmin
handles page swipes, lap, pause and resume. If tapping for the system menu
doesn't work on this page, swipe to a different page first.

## Limits

Connect IQ exposes the current and next steps, not the whole workout or a
second simultaneous target. The chart previews only known timed targets of
the same kind. The field shows live sensor readings, not smoothed or lap
averages in the center. For other target types it labels the target instead
of inventing a power or heart-rate range.

Time, distance and calorie countdowns use changes since the observed step
start. If you add the field mid-step, remaining progress may show `--` until
the next step. Open steps show **Lap**. If the device refuses workout access,
the field shows **Workout access denied** instead of simulated data.

## Build and test (Windows PowerShell)

Install the Garmin Connect IQ SDK, Java and the `edge850` device profile via
Garmin's SDK Manager. Generate a developer key using the Monkey C extension
in VS Code. Keep the private key outside this repository.

```powershell
$sdk = (Get-Content "$env:APPDATA\Garmin\ConnectIQ\current-sdk.cfg" -Raw).Trim()
$key = "C:\path\to\developer_key.der"
& "$sdk\bin\monkeyc.bat" -f monkey.jungle -d edge850 -y $key -o bin\WorkoutSteps.prg -l 2 -w -r
```

Start the simulator and wait for its window before running `monkeydo`:

```powershell
& "$sdk\bin\connectiq.bat"
& "$sdk\bin\monkeyc.bat" -f monkey.jungle -d edge850 -y $key -o bin\Tests.prg -l 2 -w -t
& "$sdk\bin\monkeydo.bat" bin\Tests.prg edge850 /t
& "$sdk\bin\monkeydo.bat" bin\WorkoutSteps.prg edge850
```

For a manual check, use the simulator's **1 Field A** layout. Under
**Simulation > Activity Data**, load a **Workout FIT File** (not a recorded
activity), start playback and the activity timer. Check step transitions,
pause/resume, the chart and notes. Confirm tap behavior and workout values
on the physical Edge before relying on the field during a ride.