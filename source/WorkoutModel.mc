import Toybox.Activity;
import Toybox.Lang;

class Step {
    var name as String;
    var notes as String;
    var durationType as Activity.WorkoutStepDurationType;
    var duration as Float?;
    var target as Activity.WorkoutStepTargetType;
    var low as Number;
    var high as Number;

    function initialize(info as Activity.WorkoutStepInfo) {
        name = info.name == null ? "" : info.name;
        notes = info.notes == null ? "" : info.notes;
        var part = info.step;
        if (part instanceof Activity.WorkoutIntervalStep) {
            var rest = info.intensity == Activity.WORKOUT_INTENSITY_REST ||
                       info.intensity == Activity.WORKOUT_INTENSITY_RECOVERY;
            part = rest ? part.restStep : part.activeStep;
        }
        durationType = part.durationType;
        duration = part.durationValue == null ? null : part.durationValue.toFloat();
        target = part.targetType;
        var complete = part.targetValueLow != null && part.targetValueHigh != null;
        low = complete ? part.targetValueLow : 0;
        high = complete ? part.targetValueHigh : 0;
    }

    function sameStep(other as Step) as Boolean {
        return target == other.target && low == other.low && high == other.high &&
            durationType == other.durationType && duration == other.duration &&
            name.equals(other.name) && notes.equals(other.notes);
    }

    function heartRate() as Boolean {
        return target == Activity.WORKOUT_STEP_TARGET_HEART_RATE ||
               target == Activity.WORKOUT_STEP_TARGET_HEART_RATE_LAP;
    }

    function power() as Boolean {
        return target == Activity.WORKOUT_STEP_TARGET_POWER ||
            target == Activity.WORKOUT_STEP_TARGET_POWER_3S ||
            target == Activity.WORKOUT_STEP_TARGET_POWER_10S ||
            target == Activity.WORKOUT_STEP_TARGET_POWER_30S ||
            target == Activity.WORKOUT_STEP_TARGET_POWER_LAP;
    }

    function hasRange() as Boolean {
        return (power() || heartRate()) && high > 0 && low >= 0 && high >= low;
    }

    function label() as String {
        if (hasRange()) {
            return low.toString() + (low == high ? "" : "-" + high.toString()) +
                (heartRate() ? " bpm" : " W");
        }
        if (heartRate()) { return "Heart rate"; }
        if (power()) { return "Power"; }
        if (target == Activity.WORKOUT_STEP_TARGET_OPEN) { return "Open"; }
        if (target == Activity.WORKOUT_STEP_TARGET_CADENCE) { return "Cadence"; }
        if (target == Activity.WORKOUT_STEP_TARGET_SPEED) { return "Speed"; }
        return "Other target";
    }
}

class WorkoutModel {
    const CAPACITY = 300;
    var current as Step?;
    var upcoming as Step?;
    var time as Number?;
    var distance as Float?;
    var live as Number?;
    var maximum as Number?;
    var remaining as Float?;
    var paused as Boolean = false;
    var values as Array<Number?> = new [CAPACITY] as Array<Number?>;
    var lows as Array<Number> = new [CAPACITY] as Array<Number>;
    var highs as Array<Number> = new [CAPACITY] as Array<Number>;
    var head as Number = 0;
    var count as Number = 0;

    private var total as Number = 0;
    private var samples as Number = 0;
    private var baseline as Float?;
    private var boundary as Boolean = false;
    private var lastSample as Number?;

    function reset() as Void {
        current = null;
        upcoming = null;
        count = 0;
        head = 0;
        baseline = null;
        lastSample = null;
        boundary = false;
        time = null;
        distance = null;
        live = null;
        remaining = null;
        maximum = null;
        samples = 0;
        total = 0;
    }

    function stepChanged() as Void {
        // A callback is the only way to distinguish identical consecutive steps.
        boundary = true;
    }

    function average() as Number? {
        return samples == 0 ? null : (total + samples / 2) / samples;
    }

    private function progressValue(step as Step, info as Activity.Info) as Float? {
        switch (step.durationType) {
            case Activity.WORKOUT_STEP_DURATION_TIME:
                return time == null ? null : time / 1000.0;
            case Activity.WORKOUT_STEP_DURATION_DISTANCE:
                return distance;
            case Activity.WORKOUT_STEP_DURATION_CALORIES:
                var calories = info.calories;
                return calories == null ? null : calories.toFloat();
        }
        return null;
    }

    function update(info as Activity.Info, step as Step, next as Step?) as Boolean {
        var previous = current;
        var changed = boundary || previous == null || !step.sameStep(previous);
        time = info.timerTime;
        distance = info.elapsedDistance;
        paused = info.timerState != Activity.TIMER_STATE_ON;
        var progress = progressValue(step, info);
        if (changed) {
            if (previous == null || previous.heartRate() != step.heartRate()) {
                count = 0;
            }
            // If the field was added mid-step, there is no trustworthy start time.
            baseline = boundary || previous != null || time == 0 ? progress : null;
            boundary = false;
            maximum = null;
            total = 0;
            samples = 0;
            remaining = null;
        }
        current = step;
        upcoming = next;
        live = step.heartRate() ? info.currentHeartRate : (step.power() ? info.currentPower : null);
        if (paused && !changed) { return false; }

        var length = step.duration;
        if (baseline != null && progress != null && length != null && length > 0 && progress >= baseline) {
            remaining = length - (progress - baseline);
            if (remaining < 0) { remaining = 0.0; }
        } else {
            remaining = null;
        }
        if (paused || time == null || time == lastSample) { return changed; }
        lastSample = time;
        if (live != null) {
            total += live;
            samples++;
            if (maximum == null || live > maximum) { maximum = live; }
        }
        values[head] = live;
        lows[head] = step.hasRange() ? step.low : 0;
        highs[head] = step.hasRange() ? step.high : 0;
        head = (head + 1) % CAPACITY;
        if (count < CAPACITY) { count++; }
        return changed;
    }
}
