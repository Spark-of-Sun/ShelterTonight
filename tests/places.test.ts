import { test } from 'node:test';
import assert from 'node:assert/strict';
import { placeKey, readPlace, zipIn } from '../src/lib/places.ts';

test('a city is not cut into a city and a state that does not exist', () => assert.deepEqual(readPlace('Santa Fe'), [{ key: 'santa fe' }]));
test('the state can be a code or a name, with or without a space', () => {
  for (const x of ['Seattle, WA', 'Seattle,WA', 'seattle wa', 'Seattle, Washington']) assert.deepEqual(readPlace(x)[0], { key: 'seattle', state: 'WA' });
  assert.deepEqual(readPlace('Charleston, West Virginia')[0], { key: 'charleston', state: 'WV' });
  assert.deepEqual(readPlace('Washington, D.C.')[0], { key: 'washington', state: 'DC' });
});
test('a city that ends in a state name is also tried whole', () => assert.deepEqual(readPlace('Port Washington').at(-1), { key: 'port washington' }));
test('Mount is not read as Montana', () => assert.deepEqual(readPlace('Rocky Mount'), [{ key: 'rocky mt' }]));
test('spellings of the same name match', () => {
  assert.equal(placeKey('Saint Louis'), placeKey('St. Louis'));
  assert.equal(placeKey('Cañon City'), placeKey('Canon City'));
  assert.equal(placeKey("Coeur d'Alene"), placeKey('Coeur dAlene'));
  assert.equal(placeKey('Winston-Salem'), placeKey('winston salem'));
});
test('a ZIP code at the end is used', () => {
  assert.equal(zipIn('98104'), '98104'); assert.equal(zipIn('98104-1234'), '98104'); assert.equal(zipIn('Seattle WA 98104'), '98104');
  assert.equal(zipIn('Seattle'), null); assert.equal(zipIn('981045'), null);
});
