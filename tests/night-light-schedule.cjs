// Run with: node tests/night-light-schedule.cjs
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');

process.env.TZ = 'Europe/Warsaw';
const schedule = vm.createContext({ Date });
vm.runInContext(fs.readFileSync(path.join(__dirname, '../services/NightLightSchedule.js'), 'utf8')
    .replace(/^\.pragma library\s*/, ''), schedule);

for (const time of ['00:00', '07:00', '21:00', '23:59'])
    assert.equal(schedule.validTime(time), true, time);
for (const time of ['', '7:00', '24:00', '12:60', 'hello', null])
    assert.equal(schedule.validTime(time), false, String(time));

function check(now, start, end, active, next) {
    const state = schedule.state(new Date(now), start, end);
    assert.equal(state.active, active, now);
    assert.equal(state.nextTransition, new Date(next).getTime(), `next transition at ${now}`);
    assert.ok(state.nextTransition > new Date(now).getTime());
}

check('2026-02-01T20:59:59', '21:00', '07:00', false, '2026-02-01T21:00:00');
check('2026-02-01T21:00:00', '21:00', '07:00', true, '2026-02-02T07:00:00');
check('2026-02-02T00:00:00', '21:00', '07:00', true, '2026-02-02T07:00:00');
check('2026-02-02T06:59:59', '21:00', '07:00', true, '2026-02-02T07:00:00');
check('2026-02-02T07:00:00', '21:00', '07:00', false, '2026-02-02T21:00:00');
check('2026-02-01T08:00:00', '09:00', '17:00', false, '2026-02-01T09:00:00');
check('2026-02-01T09:00:00', '09:00', '17:00', true, '2026-02-01T17:00:00');
check('2026-02-01T17:00:00', '09:00', '17:00', false, '2026-02-02T09:00:00');
check('2026-02-01T23:59:59', '00:00', '07:00', false, '2026-02-02T00:00:00');
// Transitions across daylight-saving changes use local clock times, not +24 hours.
check('2026-03-28T21:00:00', '21:00', '07:00', true, '2026-03-29T07:00:00');
check('2026-10-24T21:00:00', '21:00', '07:00', true, '2026-10-25T07:00:00');
// A manual override expires exactly at the next transition, including after suspend.
const overrideUntil = schedule.state(new Date('2026-02-01T22:00:00'), '21:00', '07:00').nextTransition;
assert.ok(overrideUntil > new Date('2026-02-02T06:59:59').getTime());
assert.ok(!(overrideUntil > new Date('2026-02-02T07:00:00').getTime()));
assert.equal(schedule.state(new Date('2026-02-02T08:00:00'), '21:00', '07:00').active, false);
console.log('Night Light schedule tests passed (validation, boundaries, overnight, daytime, DST, override expiry).');
