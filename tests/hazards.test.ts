import { test } from 'node:test';
import assert from 'node:assert/strict';
import { classify, pickAlert } from '../src/lib/hazards.ts';
const now = Date.parse('2027-01-10T20:00:00-08:00');
const a = (event: string, severity = 'Moderate', o = {}) => ({ event, severity, status: 'Actual', messageType: 'Alert', ends: '2027-01-11T08:00:00-08:00', ...o });

test('real alert names map to the right kind', () => {
  for (const [name, kind] of [['Extreme Cold Warning', 'Cold'], ['Winter Storm Warning', 'Snow'], ['Heat Advisory', 'Heat'],
    ['Flash Flood Warning', 'Flood'], ['Wind Advisory', 'Wind'], ['Air Quality Alert', 'Air']] as const) assert.equal(classify(name)?.[0], kind);
});
test('alerts for boats and drills are ignored', () => {
  for (const n of ['Small Craft Advisory', 'Gale Warning', 'Heavy Freezing Spray Warning', 'Test Message']) assert.equal(classify(n), null);
});
test('the most serious alert wins', () => assert.equal(pickAlert([a('Wind Advisory'), a('Extreme Cold Warning', 'Extreme')], now)?.kind, 'Cold'));
test('ended, cancelled and minor alerts are dropped', () => assert.equal(pickAlert([
  a('Wind Advisory', 'Moderate', { ends: '2027-01-10T19:00:00-08:00' }), a('Flood Warning', 'Severe', { messageType: 'Cancel' }), a('Frost Advisory', 'Minor')], now), null));
