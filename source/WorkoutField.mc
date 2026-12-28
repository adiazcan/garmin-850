import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class WorkoutField extends WatchUi.DataField {
    private var model as WorkoutModel = new WorkoutModel();
    private var screen as WorkoutScreen = new WorkoutScreen();
    private var denied as Boolean = false;
    private var fullPage as Boolean = false;
    private var pages as Array<String> = [];
    private var page as Number = -1;

    function initialize() {
        DataField.initialize();
    }

    function onWorkoutStarted() as Void {
        onTimerReset();
        model.stepChanged();
    }

    function onWorkoutStepComplete() as Void {
        model.stepChanged();
    }

    function onTimerReset() as Void {
        model.reset();
        page = -1;
        pages = [];
        screen.zoom = false;
        denied = false;
    }

    function compute(info as Activity.Info) as Void {
        if (denied) { return; }
        try {
            var current = Activity.getCurrentWorkoutStep();
            if (current == null) {
                if (model.current != null) { onTimerReset(); }
                return;
            }
            var next = Activity.getNextWorkoutStep();
            if (model.update(info, new Step(current), next == null ? null : new Step(next))) {
                page = -1;
                pages = [];
            }
        } catch (e instanceof Lang.OperationNotAllowedException) {
            onTimerReset();
            denied = true;
        }
    }

    private function addNotes(title as String, step as Step?) as Void {
        if (step == null || step.notes.length() == 0) { return; }
        var font = Graphics.FONT_SMALL;
        var lines = 425 / Graphics.getFontHeight(font) - 2;
        var text = Graphics.fitTextToArea(step.notes, font, 380,
            Graphics.getFontHeight(font) * (step.notes.length() + 1), false);
        if (text == null) { text = step.notes; }
        var start = 0;
        var line = 0;
        var chars = text.toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            if (chars[i] != '\n') { continue; }
            line++;
            if (line == lines) {
                pages.add(title + "\n\n" + text.substring(start, i));
                start = i + 1;
                line = 0;
            }
        }
        if (start < chars.size()) { pages.add(title + "\n\n" + text.substring(start, null)); }
    }

    function tap(x as Number, y as Number) as Boolean {
        if (!fullPage || model.current == null) { return false; }
        if (page >= 0) {
            if (y < 520) { return false; }
            if (x < 140 && page > 0) { page--; }
            else if (x >= 280 && page + 1 < pages.size()) { page++; }
            else if (x >= 140 && x < 280) { page = -1; }
            else { return false; }
        } else if (y >= 178 && y < 240 && x >= 135 && x <= 285) {
            if (pages.size() == 0) {
                addNotes("Current step", model.current);
                addNotes("Next step", model.upcoming);
            }
            if (pages.size() == 0) { return false; }
            page = 0;
        } else if ((y >= 240 || (x >= 300 && y >= 185)) && y < 389) {
            screen.zoom = !screen.zoom;
        } else {
            return false;
        }
        WatchUi.requestUpdate();
        return true;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_WHITE);
        dc.clear();
        fullPage = dc.getWidth() == 420 && dc.getHeight() == 600;
        if (!fullPage || denied || model.current == null) {
            var message = !fullPage ? "Use 1 field" :
                (denied ? "Workout access denied" : "No active workout");
            dc.drawText(dc.getWidth()/2, dc.getHeight()/2, fullPage ? Graphics.FONT_MEDIUM : Graphics.FONT_XTINY,
                message, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (page >= 0) {
            screen.drawNotes(dc, pages, page);
        } else {
            screen.draw(dc, model);
        }
    }
}
