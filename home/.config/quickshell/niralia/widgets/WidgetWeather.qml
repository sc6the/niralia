pragma Singleton
import QtQuick
import Quickshell

// Weather from open-meteo.com for the city typed into the widget. Nothing is sent without a city.
Singleton {
    id: weather
    property var reports: ({})
    property var pending: ({})

    function describe(code: int, night: bool): var {
        if (code <= 1) return {icon: night ? "\u{f0594}" : "\u{f0599}", name: "Clear"};
        if (code === 2) return {icon: "\u{f0595}", name: "Partly cloudy"};
        if (code === 3) return {icon: "\u{f0590}", name: "Cloudy"};
        if (code <= 48) return {icon: "\u{f0591}", name: "Fog"};
        if (code >= 95) return {icon: "\u{f0593}", name: "Thunderstorm"};
        if (code >= 71 && code <= 77 || code === 85 || code === 86) return {icon: "\u{f0598}", name: "Snow"};
        return {icon: "\u{f0597}", name: code <= 57 ? "Drizzle" : "Rain"};
    }
    function get(url: string, done: var): void {
        const request = new XMLHttpRequest();
        request.onreadystatechange = () => {
            if (request.readyState !== XMLHttpRequest.DONE)
                return;
            let answer = null;
            try { answer = request.status === 200 ? JSON.parse(request.responseText) : null; } catch (error) {}
            done(answer);
        };
        request.open("GET", url);
        request.send();
    }
    function store(city: string, report: var): void {
        reports = Object.assign({}, reports, {[city]: Object.assign({time: Date.now()}, report)});
        delete pending[city];
    }
    function refresh(city: string, force: bool): void {
        const age = Date.now() - (reports[city]?.time ?? 0);
        if (!city || pending[city] || age < (force ? 10000 : reports[city]?.error ? 60000 : 1500000))
            return;
        pending[city] = true;
        const failed = message => store(city, Object.assign({}, reports[city] ?? {}, {error: message}));
        get("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(city), places => {
            const place = places?.results?.[0];
            if (!place)
                return failed(places ? "City not found" : "No connection");
            get(`https://api.open-meteo.com/v1/forecast?latitude=${place.latitude}&longitude=${place.longitude}`
                + "&current=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=5", data => {
                if (!data?.current)
                    return failed("No connection");
                store(city, {place: place.name, temperature: Math.round(data.current.temperature_2m),
                             now: describe(data.current.weather_code, !data.current.is_day),
                             days: data.daily.time.map((day, index) => ({day: day, sky: describe(data.daily.weather_code[index], false),
                                 high: Math.round(data.daily.temperature_2m_max[index]), low: Math.round(data.daily.temperature_2m_min[index])}))});
            });
        });
    }
}
