import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;

(:test)
module Fixture {
    function powerStep() as Step {
        var info = new Activity.WorkoutStepInfo();
        var step = new Activity.WorkoutStep();
        step.durationType = Activity.WORKOUT_STEP_DURATION_TIME;
        step.durationValue = 210;
        step.targetType = Activity.WORKOUT_STEP_TARGET_POWER;
        step.targetValueLow = 290;
        step.targetValueHigh = 330;
        info.step = step;
        info.name = "Work";
        info.notes = "";
        return new Step(info);
    }
}

(:test)
function repeatedSteps(logger as Test.Logger) as Boolean {
    var model = new WorkoutModel();
    var info = new Activity.Info();
    info.timerState = Activity.TIMER_STATE_ON;
    info.timerTime = 0;
    info.currentPower = 300;
    model.update(info, Fixture.powerStep(), Fixture.powerStep());
    info.timerTime = 1000;
    info.currentPower = 324;
    model.update(info, Fixture.powerStep(), Fixture.powerStep());
    Test.assertEqual(312, model.average());
    Test.assertEqual(324, model.maximum);
    Test.assertEqual(209.0, model.remaining);
    info.timerState = Activity.TIMER_STATE_PAUSED;
    info.currentPower = 500;
    model.update(info, Fixture.powerStep(), Fixture.powerStep());
    Test.assertEqual(2, model.count);
    Test.assertEqual(324, model.maximum);
    info.timerState = Activity.TIMER_STATE_ON;
    model.stepChanged();
    info.timerTime = 2000;
    info.currentPower = null;
    model.update(info, Fixture.powerStep(), null);
    Test.assert(model.average() == null && model.maximum == null);
    Test.assertEqual(210.0, model.remaining);
    info.timerTime = 3000;
    info.currentPower = 0;
    model.update(info, Fixture.powerStep(), null);
    Test.assertEqual(0, model.average());
    Test.assertEqual(0, model.maximum);
    return true;
}

(:test)
function durationAndSensorChanges(logger as Test.Logger) as Boolean {
    var model = new WorkoutModel();
    var info = new Activity.Info();
    info.timerState = Activity.TIMER_STATE_ON;
    info.timerTime = 33000;
    info.currentPower = 320;
    model.update(info, Fixture.powerStep(), null);
    Test.assert(model.remaining == null);
    var hr = Fixture.powerStep();
    hr.target = Activity.WORKOUT_STEP_TARGET_HEART_RATE;
    hr.low = 145;
    hr.high = 165;
    hr.durationType = Activity.WORKOUT_STEP_DURATION_DISTANCE;
    hr.duration = 500.0;
    info.timerTime = 34000;
    info.elapsedDistance = 1200.0;
    info.currentHeartRate = 153;
    model.update(info, hr, null);
    Test.assertEqual(153, model.average());
    Test.assertEqual(1, model.count);
    info.elapsedDistance = 1400.0;
    info.timerTime = 35000;
    model.update(info, hr, null);
    Test.assertEqual(300.0, model.remaining);
    info.elapsedDistance = 1701.0;
    info.timerTime = 36000;
    model.update(info, hr, null);
    Test.assertEqual(0.0, model.remaining);
    model.reset();
    Test.assert(model.current == null && model.count == 0 && model.average() == null);
    return true;
}

(:test)
function historyWraps(logger as Test.Logger) as Boolean {
    var model = new WorkoutModel();
    var step = Fixture.powerStep();
    var info = new Activity.Info();
    info.timerState = Activity.TIMER_STATE_ON;
    for (var i = 0; i < 302; i++) {
        info.timerTime = i * 1000;
        info.currentPower = i;
        model.update(info, step, null);
    }
    Test.assertEqual(300, model.count);
    Test.assertEqual(2, model.values[model.head]);
    Test.assertEqual(301, model.maximum);
    return true;
}

(:test)
function calorieAndOpenSteps(logger as Test.Logger) as Boolean {
    var model = new WorkoutModel();
    var step = Fixture.powerStep();
    step.durationType = Activity.WORKOUT_STEP_DURATION_CALORIES;
    step.duration = 100.0;
    var info = new Activity.Info();
    info.timerState = Activity.TIMER_STATE_ON;
    info.timerTime = 5000;
    info.calories = 18;
    model.stepChanged();
    model.update(info, step, null);
    info.timerTime = 7000;
    info.calories = 20;
    model.update(info, step, null);
    Test.assertEqual(98.0, model.remaining);
    var open = Fixture.powerStep();
    open.durationType = Activity.WORKOUT_STEP_DURATION_OPEN;
    open.duration = null;
    open.target = Activity.WORKOUT_STEP_TARGET_OPEN;
    model.update(info, open, null);
    Test.assert(model.remaining == null && !open.hasRange());
    return true;
}

(:test)
function renderWorkoutStates(logger as Test.Logger) as Boolean {
    var bitmap = Graphics.createBufferedBitmap({:width => 420, :height => 600}).get() as Graphics.BufferedBitmap;
    var dc = bitmap.getDc();
    var screen = new WorkoutScreen();
    var model = new WorkoutModel();
    var info = new Activity.Info();
    info.timerState = Activity.TIMER_STATE_ON;
    info.timerTime = 0;
    var work = Fixture.powerStep();
    model.update(info, work, work);
    screen.draw(dc, model);
    info.timerTime = 209000;
    info.currentPower = 324;
    model.update(info, work, work);
    screen.draw(dc, model);
    var hr = Fixture.powerStep();
    hr.target = Activity.WORKOUT_STEP_TARGET_HEART_RATE;
    hr.low = 145;
    hr.high = 165;
    info.timerTime = 3700000;
    info.currentHeartRate = 153;
    info.elapsedDistance = 123456.0;
    model.update(info, hr, null);
    screen.zoom = true;
    screen.draw(dc, model);
    Test.assertEqual("145-165 bpm", hr.label());
    Test.assertEqual("1:01:40", screen.clock(3700));
    return true;
}
