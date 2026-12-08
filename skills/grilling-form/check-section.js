#!/usr/bin/env node
// The check for a section document before it is written to a grilling
// page's db: prints the question codes, or fails naming every problem.
//
//     node check-section.js <section.json>
//
// The shape it checks is the one templates/board.html renders; SKILL.md
// describes it.
const STATES = ['queued', 'working', 'you', 'final', 'confirmed', 'recorded', 'parked'];
const KINDS = ['choice', 'open', 'note'];

function checkSection(s) {
  const errors = [];
  const need = (cond, msg) => { if (!cond) errors.push(msg); };
  const text = (v) => typeof v === 'string' && v.trim() !== '';

  need(text(s.id) && /^[A-Za-z0-9_\-.~]+$/.test(s.id), 'id: a non-empty db document id');
  need(text(s.title), 'title: missing');
  need(text(s.paragraph), 'paragraph: every section opens with a plain-words paragraph on the problem');
  need(STATES.includes(s.state), `state: "${s.state}" is not one of ${STATES.join(', ')}`);
  need(s.settled === undefined || (Array.isArray(s.settled) && s.settled.every(
    (l) => Array.isArray(l) && l.length === 2 && l.every(text))), 'settled: a list of [code, text] pairs');

  const qs = s.questions === undefined ? [] : s.questions;
  need(Array.isArray(qs), 'questions: a list');
  if (s.state === 'you') need(Array.isArray(qs) && qs.length > 0, 'questions: a round waiting on you needs questions');
  if (s.state === 'final') need(text(s.final), 'final: a final check needs its final HTML');

  const seen = new Set();
  const codes = [];
  (Array.isArray(qs) ? qs : []).forEach((q, i) => {
    const code = text(q.code) ? q.code : `question ${i + 1}`;
    need(text(q.code), `${code}: no code`);
    need(!seen.has(q.code), `${code}: the code appears twice`);
    seen.add(q.code);
    codes.push(q.code);
    need(text(q.title), `${code}: no title`);
    need(KINDS.includes(q.kind), `${code}: kind "${q.kind}" is not one of ${KINDS.join(', ')}`);
    if (q.kind === 'choice') {
      const opts = Array.isArray(q.options) ? q.options : [];
      need(opts.length >= 2, `${code}: a choice needs at least two options`);
      need(opts.every((o) => Array.isArray(o) && text(o[0]) && text(o[1])), `${code}: each option is [key, html, recommended?]`);
      need(opts.some((o) => Array.isArray(o) && o[2] === true), `${code}: mark the recommended option`);
    }
    // A body restates a decision in a clause; a reference like "Q3 B"
    // sends the operator to look something up.
    [q.body, q.why, ...(Array.isArray(q.options) ? q.options.map((o) => Array.isArray(o) ? o[1] : '') : [])]
      .filter((t) => typeof t === 'string')
      .forEach((t) => {
        const m = /\bQ\d+ [A-Z]\b/.exec(t);
        if (m) errors.push(`${code}: names "${m[0]}"; restate that decision in a clause instead`);
      });
  });
  return { errors, codes };
}

module.exports = { checkSection };

if (require.main === module) {
  const fs = require('fs');
  const file = process.argv[2];
  if (!file) { console.error('usage: node check-section.js <section.json>'); process.exit(2); }
  let doc;
  try { doc = JSON.parse(fs.readFileSync(file, 'utf8')); } catch (e) { console.error(`${file}: ${e.message}`); process.exit(1); }
  const { errors, codes } = checkSection(doc);
  if (errors.length) { errors.forEach((e) => console.error(e)); process.exit(1); }
  console.log(`${doc.id} (${doc.state}): ${codes.length} questions: ${codes.join(' ')}`);
}
