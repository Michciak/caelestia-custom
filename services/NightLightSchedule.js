.pragma library

function validTime(value) {
    return typeof value === "string" && /^([01]\d|2[0-3]):[0-5]\d$/.test(value);
}

function minutes(value) {
    const parts = value.split(":");
    return Number(parts[0]) * 60 + Number(parts[1]);
}

// Local wall-clock times, including overnight ranges and daylight-saving changes.
function state(now, start, end) {
    const current = now.getHours() * 60 + now.getMinutes();
    const from = minutes(start);
    const to = minutes(end);
    const active = from < to ? current >= from && current < to : current >= from || current < to;
    const transitions = [from, to].map(value => {
        const date = new Date(now.getTime());
        date.setHours(Math.floor(value / 60), value % 60, 0, 0);
        if (date.getTime() <= now.getTime()) {
            date.setDate(date.getDate() + 1);
            date.setHours(Math.floor(value / 60), value % 60, 0, 0);
        }
        return date.getTime();
    });
    return { active: active, nextTransition: Math.min.apply(null, transitions) };
}
