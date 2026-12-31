//@ pragma UseQApplication
import Quickshell

ShellRoot {
    VolumeOsd {}
    PowerMenu {}
    CalendarWeatherPopup {}
    ScreenFrame {}
    WaybarWeather { id: weather }
    TouchpadMap {}
    ClipboardPanel {}
    ShortcutsPanel { weatherMode: weather.mode }
}
