import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class WorkoutApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var field = new WorkoutField();
        return [field, new WorkoutInput(field)];
    }
}

class WorkoutInput extends WatchUi.InputDelegate {
    private var field as WorkoutField;

    function initialize(view as WorkoutField) {
        InputDelegate.initialize();
        field = view;
    }

    function onTap(event as WatchUi.ClickEvent) as Boolean {
        var point = event.getCoordinates();
        return field.tap(point[0], point[1]);
    }
}
