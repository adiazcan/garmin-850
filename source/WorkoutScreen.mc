import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

class WorkoutScreen {
    const INK = 0x121518;
    const MUTED = 0x53575A;
    const GRAY = 0xE4E5E6;
    const GREEN = 0x49A83A;
    const ORANGE = 0xE26B27;
    const BLUE = 0x343CD4;
    const RED = 0xCE3535;
    const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    var zoom as Boolean = false;
    private var miles as Boolean = System.getDeviceSettings().distanceUnits == System.UNIT_STATUTE;

    private function color(dc as Graphics.Dc, value as Number) as Void {
        dc.setColor(value, Graphics.COLOR_TRANSPARENT);
    }

    private function text(dc as Graphics.Dc, x as Number, y as Number, width as Number,
                          font as Graphics.FontType, value as String, ink as Number) as Void {
        if (dc.getTextWidthInPixels(value, font) > width) {
            font = Graphics.FONT_SMALL;
            if (dc.getTextWidthInPixels(value, font) > width) {
                font = Graphics.FONT_XTINY;
                value = Graphics.fitTextToArea(value, font, width, dc.getFontHeight(font), true) as String;
            }
        }
        color(dc, ink);
        dc.drawText(x, y, font, value, CENTER);
    }

    function clock(seconds as Number) as String {
        var minutes = seconds / 60;
        var prefix = minutes >= 60 ? (minutes / 60).toString() + ":" + (minutes % 60).format("%02d") : minutes.toString();
        return prefix + ":" + (seconds % 60).format("%02d");
    }

    private function distance(meters as Float) as String {
        return (meters / (miles ? 1609.344 : 1000.0)).format("%.1f");
    }

    private function duration(step as Step, amount as Float?) as String {
        if (step.durationType == Activity.WORKOUT_STEP_DURATION_OPEN) { return "Lap"; }
        if (amount == null) { return "--"; }
        switch (step.durationType) {
            case Activity.WORKOUT_STEP_DURATION_TIME:
                return clock(Math.ceil(amount).toNumber());
            case Activity.WORKOUT_STEP_DURATION_DISTANCE:
                if (amount < 1000 && !miles) { return Math.ceil(amount).toNumber().toString() + " m"; }
                return distance(amount) + (miles ? " mi" : " km");
            case Activity.WORKOUT_STEP_DURATION_CALORIES:
                return Math.ceil(amount).toNumber().toString() + " cal";
        }
        return "--";
    }

    private function reading(n as Number?) as String {
        return n == null ? "--" : n.toString();
    }

    private function gauge(dc as Graphics.Dc, model as WorkoutModel, step as Step) as Void {
        dc.setAntiAlias(true);
        dc.setPenWidth(26);
        color(dc, GRAY);
        dc.drawArc(210, 182, 160, Graphics.ARC_COUNTER_CLOCKWISE, 43, 137);
        if (step.hasRange()) {
            color(dc, GREEN);
            dc.drawArc(210, 182, 160, Graphics.ARC_COUNTER_CLOCKWISE, 58, 122);
            var live = model.live;
            if (live != null) {
                var span = Math.max(1, step.high - step.low);
                var offset = (live - (step.low + step.high) / 2.0) * 64 / span;
                var angle = Math.max(-46, Math.min(46, offset)) * Math.PI / 180;
                var dx = Math.sin(angle);
                var dy = -Math.cos(angle);
                dc.setPenWidth(10);
                color(dc, INK);
                dc.drawLine(210+dx*144, 182+dy*144, 210+dx*176, 182+dy*176);
                dc.setPenWidth(5);
                color(dc, Graphics.COLOR_WHITE);
                dc.drawLine(210+dx*146, 182+dy*146, 210+dx*174, 182+dy*174);
            }
        }
        dc.setPenWidth(1);
        dc.setAntiAlias(false);
        text(dc, 210, 85, 196, Graphics.FONT_NUMBER_MEDIUM, reading(model.live), INK);
        text(dc, 54, 102, 98, Graphics.FONT_TINY, "AVG", MUTED);
        text(dc, 366, 102, 98, Graphics.FONT_TINY, "MAX", MUTED);
        text(dc, 54, 143, 100, Graphics.FONT_NUMBER_MILD, reading(model.average()), INK);
        text(dc, 366, 143, 100, Graphics.FONT_NUMBER_MILD, reading(model.maximum), INK);
        if (step.power()) {
            color(dc, INK);
            dc.fillPolygon([[126,132],[111,153],[121,153],[116,168],[133,146],[123,146]]);
        } else if (step.heartRate()) {
            color(dc, INK);
            dc.fillCircle(117, 146, 7);
            dc.fillCircle(128, 146, 7);
            dc.fillPolygon([[110,147],[135,147],[122,163]]);
        }
        text(dc, 222, 150, 172, Graphics.FONT_SMALL, step.label(), INK);
    }

    private function chart(dc as Graphics.Dc, model as WorkoutModel, step as Step) as Void {
        var window = zoom ? 60 : model.CAPACITY;
        var n = Math.min(model.count, window).toNumber();
        var start = (model.head - n + model.CAPACITY) % model.CAPACITY;
        var top = step.hasRange() ? step.high : 1;
        for (var i = 0; i < n; i++) {
            var k = (start + i) % model.CAPACITY;
            if (model.highs[k] > top) { top = model.highs[k]; }
            var value = model.values[k];
            if (value != null && value > top) { top = value; }
        }
        var next = model.upcoming;
        if (next != null && (!next.hasRange() || !step.hasRange() || next.heartRate() != step.heartRate())) {
            next = null;
        }
        if (next != null && next.high > top) { top = next.high; }
        var scale = 127.0 / top;
        var now = 302;
        var previousY = null as Number?;
        var previousX = 0;
        // Draw measured samples to the left of "now"; the right side is plan only.
        for (var j = 0; j < n; j++) {
            var index = (start + j) % model.CAPACITY;
            var x = now - (n - j) * 294 / window;
            var right = now - (n - j - 1) * 294 / window;
            band(dc, x, right, model.lows[index], model.highs[index], scale, ORANGE);
            var sample = model.values[index];
            if (sample == null) {
                previousY = null;
            } else {
                var y = 382 - (sample * scale).toNumber();
                color(dc, RED);
                dc.setPenWidth(3);
                if (previousY != null) { dc.drawLine(previousX, previousY, x, y); }
                else { dc.fillCircle(x, y, 2); }
                dc.setPenWidth(1);
                previousY = y;
                previousX = x;
            }
        }
        var end = now;
        var remaining = model.remaining;
        if (step.durationType == Activity.WORKOUT_STEP_DURATION_TIME && remaining != null) {
            end = Math.min(412, now + remaining * 294 / window).toNumber();
        } else {
            next = null;
        }
        if (step.hasRange()) { band(dc, now, end, step.low, step.high, scale, ORANGE); }
        if (next != null && end < 412 && next.durationType == Activity.WORKOUT_STEP_DURATION_TIME) {
            var length = next.duration;
            if (length != null) {
                var until = Math.min(412, end + length * 294 / window).toNumber();
                band(dc, end, until, next.low, next.high, scale, MUTED);
            }
        }
        color(dc, INK);
        dc.fillRectangle(now, 243, 2, 142);
        if (step.hasRange()) {
            var targetY = 382 - ((step.low + step.high) * scale / 2).toNumber();
            color(dc, MUTED);
            for (var p = 8; p < 408; p += 14) { dc.drawLine(p, targetY, p+6, targetY); }
        }
    }

    private function band(dc as Graphics.Dc, x as Number, right as Number, lo as Number,
                          hi as Number, scale as Float, accent as Number) as Void {
        if (hi <= 0 || right <= x) { return; }
        var y = 382 - (hi * scale).toNumber();
        color(dc, accent == ORANGE ? 0xFFF0CF : GRAY);
        dc.fillRectangle(x, y, right-x, 385-y);
        color(dc, accent);
        dc.fillRectangle(x, y, right-x, Math.max(4, (hi-lo)*scale));
    }

    function draw(dc as Graphics.Dc, model as WorkoutModel) as Void {
        var step = model.current as Step;
        var next = model.upcoming;
        gauge(dc, model, step);
        color(dc, 0xADAFB0);
        dc.drawLine(8, 185, 412, 185);
        text(dc, 57, 213, 100, Graphics.FONT_TINY, "STEPS", INK);
        if (step.notes.length() > 0 || (next != null && next.notes.length() > 0)) {
            text(dc, 210, 213, 140, Graphics.FONT_TINY, "Notes >", BLUE);
        }
        text(dc, 358, 213, 108, Graphics.FONT_TINY, zoom ? "1 min" : "5 min", BLUE);
        chart(dc, model, step);

        color(dc, GRAY);
        dc.fillRectangle(8, 390, 404, 48);
        dc.fillRectangle(8, 442, 404, 48);
        color(dc, ORANGE);
        dc.fillRectangle(8, 390, 7, 48);
        text(dc, 75, 414, 116, Graphics.FONT_SMALL, duration(step, model.remaining), INK);
        color(dc, 0xF8E3BD);
        dc.fillRectangle(137, 390, 275, 48);
        var remaining = model.remaining;
        var length = step.duration;
        if (remaining != null && length != null && length > 0) {
            color(dc, ORANGE);
            dc.fillRectangle(137, 390, 275 * (1 - remaining / length), 48);
        }
        var title = step.name.length() > 0 ? step.name : step.label();
        text(dc, 274, 414, 260, Graphics.FONT_TINY, model.paused ? "Paused" : title, INK);
        if (next != null) {
            color(dc, MUTED);
            dc.fillRectangle(8, 442, 7, 48);
            color(dc, Graphics.COLOR_WHITE);
            dc.fillRectangle(133, 442, 4, 48);
            text(dc, 75, 466, 116, Graphics.FONT_SMALL, duration(next, next.duration), INK);
            text(dc, 274, 466, 260, Graphics.FONT_SMALL, next.label(), INK);
        } else {
            text(dc, 210, 466, 390, Graphics.FONT_TINY, "No next step", MUTED);
        }
        color(dc, BLUE);
        dc.fillRectangle(8, 498, 404, 2);
        dc.fillRectangle(209, 500, 2, 100);
        text(dc, 105, 520, 196, Graphics.FONT_TINY, "TIME", INK);
        text(dc, 315, 520, 196, Graphics.FONT_TINY, "DISTANCE", INK);
        var time = model.time;
        var meters = model.distance;
        text(dc, 105, 566, 196, Graphics.FONT_NUMBER_MILD, time == null ? "--" : clock(time / 1000), INK);
        text(dc, 294, 566, 155, Graphics.FONT_NUMBER_MILD, meters == null ? "--" : distance(meters), INK);
        text(dc, 393, 573, 42, Graphics.FONT_XTINY, miles ? "mi" : "km", INK);
    }

    function drawNotes(dc as Graphics.Dc, pages as Array<String>, page as Number) as Void {
        text(dc, 161, 39, 310, Graphics.FONT_MEDIUM, "Workout Notes", INK);
        text(dc, 366, 39, 95, Graphics.FONT_TINY, (page+1).toString()+"/"+pages.size(), MUTED);
        color(dc, GRAY);
        dc.fillRectangle(10, 75, 400, 2);
        color(dc, INK);
        dc.drawText(20, 88, Graphics.FONT_SMALL, pages[page], Graphics.TEXT_JUSTIFY_LEFT);
        var labels = ["Prev", "Close", "Next"];
        for (var i = 0; i < 3; i++) {
            if ((i == 0 && page == 0) || (i == 2 && page+1 == pages.size())) { continue; }
            color(dc, BLUE);
            dc.fillRoundedRectangle(6+i*140, 525, 128, 68, 9);
            text(dc, 70+i*140, 559, 120, Graphics.FONT_SMALL, labels[i], Graphics.COLOR_WHITE);
        }
    }
}
