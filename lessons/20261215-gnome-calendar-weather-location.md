# GNOME Calendar weather shows another city and the location search finds nothing

**Signal.** Ubuntu GNOME Calendar (50.0) shows weather for a city that is not the
user's; after turning off "Automatic Location", typing 武汉 or 江夏 into "Search
locations" matches nothing, and `gnome-calendar` logs `Unknown location ''
selected` when the field loses focus.

**Cause.** Two independent defects:

1. Automatic mode means GeoClue: `gclue_simple_new("org.gnome.Calendar",
   GCLUE_ACCURACY_LEVEL_CITY)` → coordinates → `gweather_location_find_nearest_city()`.
   On a machine without WiFi/GPS, GeoClue's `ipf` GeoIP fallback can pick the wrong
   city (here 23.13/113.27, Guangzhou, 26 km accuracy).
2. In `gnome-calendar` 50.0 the "Search locations" widget is a plain `GtkEntry`;
   `gcal-weather-settings.c` has no completion or name lookup, so typed text is
   only saved as a string and never becomes a `GWeatherLocation`. The libgweather
   database also has English names only (`Wuhan`) and no `江夏` entry, so a Chinese
   query could not match even with a working search.

**Fix.** Bypass the entry and write a serialized location into
`org.gnome.calendar weather-settings` (type `(bbsmv)`), then restart the app:

```bash
gsettings set org.gnome.calendar weather-settings "(true, false, '江夏', @mv <(uint32 2, <('江夏', 'ZHHH', false, [(0.53014376029327759, 1.9950858679547181)], @a(dd) [])>)>)"
```

Coordinates are radians; the station code `ZHHH` supplies the `Asia/Shanghai`
timezone. Verify with `G_MESSAGES_DEBUG=GcalWeatherService`: the log must show
`Got new weather service location: '江夏'` and `Received valid weather
information`, and the met.no URL must carry the intended lat/lon. A fixed
location also makes every month cell's `hold` restart the service (176 times at
startup here), but libsoup answers those identical URLs from its fresh cache, so
they do not become network requests.

**Generalisable.** For "the search box finds nothing", first check whether the
widget has any completion or lookup handler (`gtk_entry_completion`,
`gweather_location_find_by_name`) before blaming the data or the input method.
Separate the two location sources: GeoClue for automatic mode, the serialized
`GWeatherLocation` for manual mode.

Project record: `~/Projects/Mine/WLB/work/2026/Q4/12/20261215-gnome-calendar-weather-location.md`.
