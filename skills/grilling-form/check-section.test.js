// Tests for check-section.js: node --test skills/grilling-form/check-section.test.js
const { test } = require('node:test');
const assert = require('node:assert');
const { checkSection } = require('./check-section.js');

const choice = (code, extra = {}) => ({
  code, title: 'T', kind: 'choice', body: 'B',
  options: [['A', 'one', true], ['B', 'two']], ...extra,
});
const section = (extra = {}) => ({
  id: '46', label: '#46', title: 'Example', state: 'you', round: 1,
  paragraph: 'What is wrong, in plain words.', settled: [],
  questions: [choice('Q1'), { code: 'Notes', title: 'Anything else', kind: 'open' }],
  ...extra,
});

test('a well-formed round passes and lists its codes', () => {
  assert.deepStrictEqual(checkSection(section()), { errors: [], codes: ['Q1', 'Notes'] });
});

test('a section with no paragraph fails', () => {
  assert.match(checkSection(section({ paragraph: '' })).errors.join('\n'), /paragraph/);
});

test('an unknown state fails', () => {
  assert.match(checkSection(section({ state: 'done' })).errors.join('\n'), /state/);
});

test('a waiting-on-you round with no questions fails', () => {
  assert.match(checkSection(section({ questions: [] })).errors.join('\n'), /questions/);
});

test('a repeated code fails', () => {
  const r = checkSection(section({ questions: [choice('Q1'), choice('Q1')] }));
  assert.match(r.errors.join('\n'), /Q1.*twice/);
});

test('a choice with no recommended option fails', () => {
  const q = choice('Q2', { options: [['A', 'one'], ['B', 'two']] });
  assert.match(checkSection(section({ questions: [q] })).errors.join('\n'), /Q2.*recommended/);
});

test('a choice with one option fails', () => {
  const q = choice('Q2', { options: [['A', 'one', true]] });
  assert.match(checkSection(section({ questions: [q] })).errors.join('\n'), /Q2.*two options/);
});

test('an unknown kind fails', () => {
  const q = { code: 'Q3', title: 'T', kind: 'radio' };
  assert.match(checkSection(section({ questions: [q] })).errors.join('\n'), /Q3.*kind/);
});

test('a body naming another question by its code and option fails', () => {
  const q = choice('Q4', { body: 'As Q3 B said, the cache stays.' });
  assert.match(checkSection(section({ questions: [q] })).errors.join('\n'), /Q4.*Q3 B/);
});

test('a final check needs its final HTML', () => {
  const r = checkSection(section({ state: 'final', questions: [] }));
  assert.match(r.errors.join('\n'), /final/);
  assert.deepStrictEqual(checkSection(section({ state: 'final', questions: [], final: '<section></section>' })).errors, []);
});

test('a queued section needs only its paragraph', () => {
  assert.deepStrictEqual(checkSection(section({ state: 'queued', questions: [] })).errors, []);
});

test('settled lines are code and text pairs', () => {
  assert.match(checkSection(section({ settled: ['Q1 A'] })).errors.join('\n'), /settled/);
});
