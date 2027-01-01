// Tests the script the app adds to a lesson page. Run with:
//   node --test test/lesson/lesson_page_test.mjs
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import vm from 'node:vm';

const script = readFileSync(
  new URL('../../assets/lesson_page.js', import.meta.url),
  'utf8',
);

const text = 'block-v1:WBA+T1+2026+type@html+block@text';
const address = (block, handler) =>
  `/courses/course-v1:WBA+T1+2026/xblock/${block}/handler/${handler}`;

/**
 * A lesson page with the script in it. `answer` plays the server: it gets each
 * request that arrives, and returns the status and body to answer with.
 */
function openPage({
  answer = () => [200, '{}'],
  frame = false,
  isLesson = true,
  fields = [],
  isWriting = false,
} = {}) {
  const arrived = [];
  const messages = [];

  class XMLHttpRequest extends EventTarget {
    status = 0;
    readyState = 0;
    responseText = '';
    #headers = {};

    // Like a browser: a handler set as a property runs in the order it was set.
    set onload(listener) {
      this.addEventListener('load', listener);
    }

    set onreadystatechange(listener) {
      this.addEventListener('readystatechange', listener);
    }

    open(method, url, async = true) {
      Object.assign(this, { method, url, async, readyState: 1, status: 0 });
      this.#headers = {};
    }

    setRequestHeader(name, value) {
      this.#headers[name] = value;
    }

    send(body) {
      const request = { method: this.method, url: this.url, headers: this.#headers, body };
      arrived.push(request);
      const finish = () => {
        [this.status, this.responseText] = answer(request, arrived.length);
        this.readyState = 4;
        for (const event of ['readystatechange', 'load', 'loadend']) {
          this.dispatchEvent(new Event(event));
        }
      };
      this.async ? queueMicrotask(finish) : finish();
    }
  }

  const timers = [];
  const page = Object.assign(new EventTarget(), {
    XMLHttpRequest,
    console,
    queueMicrotask,
    setTimeout: (run) => timers.push(run),
    WbLesson: { postMessage: (message) => messages.push(JSON.parse(message)) },
    document: Object.assign(new EventTarget(), {
      readyState: 'loading',
      getElementById: (id) => (id === 'course-content' && isLesson ? {} : null),
      querySelector: (parts) =>
        isWriting && parts === '.step--response textarea' ? {} : null,
      querySelectorAll: (parts) => (parts === 'input, select, textarea' ? fields : []),
      documentElement: { style: {} },
      adoptedStyleSheets: [],
    }),
    CSSStyleSheet: class {
      replaceSync() {}
    },
  });
  // Every browser has it as a pair of functions.
  let warning = null;
  Object.defineProperty(page, 'onbeforeunload', {
    configurable: true,
    get: () => warning,
    set: (warn) => (warning = warn),
  });
  page.window = page;
  page.parent = frame ? {} : page;
  vm.createContext(page);
  vm.runInContext(script, page);

  return {
    arrived,
    messages,
    page,
    addScriptAgain: () => vm.runInContext(script, page),
    finishLoading: () => page.document.dispatchEvent(new Event('DOMContentLoaded')),
    signedInAgain: () => page.wbLesson.signedInAgain(),
    runTimers: () => timers.splice(0).forEach((run) => run()),
    completed: () => messages.filter((message) => message.type === 'completed'),

    /** The learner changes a field, as `change` does it. */
    fill(change) {
      change();
      page.document.dispatchEvent(new Event('input'));
    },

    /** What the page last said would happen to the answers on it. */
    answers: () =>
      messages.filter((message) => message.type === 'answers').at(-1)?.are ?? 'safe',

    /** Sends a request as the page's own code would, and records what it hears. */
    request(url, { body = '{}', headers = {}, async = true } = {}) {
      const heard = [];
      const request = new XMLHttpRequest();
      request.open('POST', url, async);
      for (const [name, value] of Object.entries(headers)) {
        request.setRequestHeader(name, value);
      }
      request.onreadystatechange = () => {
        if (request.readyState === 4) heard.push(`ready ${request.status}`);
      };
      request.onload = () => heard.push(`load ${request.status} ${request.responseText}`);
      request.addEventListener('loadend', () => heard.push('end'));
      request.send(body);
      return heard;
    },
  };
}

/**
 * A field of a page, in the part of it called `within`. A new one has what the
 * server knows as its default.
 */
function field({ within = '.problems-wrapper', block = text, submit = 'True', ...rest } = {}) {
  const wrapper = {
    dataset: { usageId: block },
    querySelector: () => (submit ? { dataset: { shouldEnableSubmitButton: submit } } : null),
  };
  return {
    type: 'text',
    tagName: 'INPUT',
    value: '',
    defaultValue: '',
    disabled: false,
    style: {},
    closest: (parts) =>
      parts === '[data-usage-id]' || parts.split(', ').includes(within) ? wrapper : null,
    ...rest,
  };
}

const settle = () => new Promise((resolve) => setImmediate(resolve));

/** Whether one answered request makes the lesson complete. */
async function completes(handler, body, status = 200) {
  const page = openPage({ answer: () => [status, body] });
  page.request(address(text, handler));
  await settle();
  return page.completed().length > 0;
}

test('text counts once the page reports it as viewed', async () => {
  assert.equal(await completes('publish_completion', '{"result": "ok"}'), true);
  assert.equal(await completes('publish_completion', '', 500), false);
});

test('a problem counts when the server graded it, right or wrong', async () => {
  const check = 'xmodule_handler/problem_check';
  for (const result of ['correct', 'incorrect', 'submitted']) {
    assert.equal(await completes(check, JSON.stringify({ success: result })), true, result);
  }
  const refused = JSON.stringify({ success: 'Problem is closed.' });
  assert.equal(await completes(check, refused), false);
  assert.equal(await completes('xmodule_handler/problem_show', '{}'), false);
});

test('a written assignment counts when its grade is final', async () => {
  const points = '<span class="grade__value__earned">2</span>';
  const graded = `<li class="step--grade is--complete is--showing">${points}`;
  assert.equal(await completes('render_grade', graded), true);
  assert.equal(await completes('render_grade', '<li class="step--grade">'), false);
  // The server never counts one that is worth no points.
  const noPoints = '<li class="step--grade is--complete is--showing">Your Grade';
  assert.equal(await completes('render_grade', noPoints), false);
  // Finishing only the writing step isn't finishing the assignment.
  assert.equal(await completes('render_submission', graded), false);
});

test('drag and drop counts when the server counts it', async () => {
  // Without a Submit button, the server counts the first drop.
  assert.equal(await completes('drop_item', '{"correct": false, "finished": false}'), true);
  // With one, a drop alone changes nothing.
  assert.equal(await completes('drop_item', '{}'), false);
  assert.equal(await completes('do_attempt', '{"correct": 1}'), true);
});

test('a survey or poll counts when the vote was accepted', async () => {
  assert.equal(await completes('vote', '{"success": true}'), true);
  assert.equal(await completes('vote', '{"success": false, "errors": ["closed"]}'), false);
});

test('the app hears which lesson is complete', async () => {
  const page = openPage();
  page.request(address(encodeURIComponent(text), 'publish_completion') + '?x=1');
  await settle();
  assert.deepEqual(page.completed(), [{ type: 'completed', block: text }]);
});

test('requests that are not about a lesson are ignored', async () => {
  const page = openPage();
  page.request('/event');
  page.request('https://example.org/publish_completion');
  await settle();
  assert.deepEqual(page.completed(), []);
});

test('adding the script twice says it once', async () => {
  const page = openPage();
  page.addScriptAgain();
  page.request(address(text, 'publish_completion'));
  await settle();
  assert.equal(page.completed().length, 1);
});

test('a lost sign-in is hidden from the page, and the answer is not lost', async () => {
  let signedIn = false;
  const page = openPage({
    answer: () => (signedIn ? [200, '{"success": "correct"}'] : [403, 'Unauthenticated']),
  });
  const heard = page.request(address(text, 'xmodule_handler/problem_check'), {
    body: 'input_1=42',
    headers: { 'X-CSRFToken': 'abc' },
  });
  await settle();
  assert.deepEqual(heard, []);
  assert.deepEqual(page.messages.at(-1), { type: 'signedOut' });

  signedIn = true;
  page.signedInAgain();
  await settle();

  assert.deepEqual(heard, ['ready 200', 'load 200 {"success": "correct"}', 'end']);
  assert.equal(page.arrived.length, 2);
  assert.deepEqual(page.arrived[1], page.arrived[0]);
  assert.equal(page.arrived[1].body, 'input_1=42');
  assert.equal(page.completed().length, 1);
});

test('requests that fail together are all repeated after one sign-in', async () => {
  let signedIn = false;
  const page = openPage({ answer: () => (signedIn ? [200, '{}'] : [401, '']) });
  const first = page.request(address(text, 'publish_completion'));
  const second = page.request(address(text, 'render_grade'));
  await settle();
  assert.equal(page.messages.filter((m) => m.type === 'signedOut').length, 1);

  signedIn = true;
  page.signedInAgain();
  await settle();

  assert.equal(first.at(-1), 'end');
  assert.equal(second.at(-1), 'end');
  assert.equal(page.arrived.length, 4);
});

test('a request refused twice is given back to the page', async () => {
  const page = openPage({ answer: () => [403, 'Unauthenticated'] });
  const heard = page.request(address(text, 'publish_completion'));
  await settle();
  page.signedInAgain();
  await settle();

  assert.deepEqual(heard, ['ready 403', 'load 403 Unauthenticated', 'end']);
  assert.equal(page.arrived.length, 2);
  assert.deepEqual(page.completed(), []);
});

test('the page gets its answer even if the app never signs in again', async () => {
  const page = openPage({ answer: () => [403, 'Unauthenticated'] });
  const heard = page.request(address(text, 'publish_completion'));
  await settle();
  page.runTimers();
  await settle();
  assert.equal(heard.at(-1), 'end');

  // A late sign-in must not send it a third time.
  page.signedInAgain();
  await settle();
  assert.equal(page.arrived.length, 2);
});

test('the same request object can be used again', async () => {
  const page = openPage();
  const request = new page.page.XMLHttpRequest();
  for (let i = 0; i < 2; i++) {
    request.open('POST', address(text, 'publish_completion'));
    request.send('{}');
    await settle();
  }
  assert.equal(page.completed().length, 2);
});

test('a page that waits for its answer is never held up', () => {
  const page = openPage({ answer: () => [403, 'Unauthenticated'] });
  const heard = page.request(address(text, 'x'), { async: false });
  assert.deepEqual(heard, ['ready 403', 'load 403 Unauthenticated', 'end']);
});

test('the page says whether it is a lesson', () => {
  const lesson = openPage();
  lesson.finishLoading();
  assert.deepEqual(lesson.messages, [{ type: 'page', isLesson: true }]);

  const notFound = openPage({ isLesson: false });
  notFound.finishLoading();
  assert.equal(notFound.messages[0].isLesson, false);
});

test('a page that the learner leaves waits for what it is sending', async () => {
  const page = openPage();
  page.request(address(text, 'publish_completion'));
  page.page.wbLesson.leave();
  assert.deepEqual(page.messages, []);
  await settle();
  assert.deepEqual(page.messages, [{ type: 'completed', block: text }, { type: 'left' }]);

  // Nobody sees the page now, so nothing on it counts any more.
  page.request(address(text, 'publish_completion'));
  await settle();
  assert.equal(page.arrived.length, 1);
});

test('it also waits for a new sign-in', async () => {
  let signedIn = false;
  const page = openPage({ answer: () => (signedIn ? [200, '{}'] : [403, '']) });
  page.request(address(text, 'publish_completion'));
  page.page.wbLesson.leave();
  await settle();
  assert.deepEqual(page.messages, [{ type: 'signedOut' }]);

  signedIn = true;
  page.signedInAgain();
  await settle();
  assert.deepEqual(page.messages.slice(1), [
    { type: 'completed', block: text },
    { type: 'left' },
  ]);
});

test('a page with nothing to send can go at once', () => {
  const page = openPage();
  page.page.wbLesson.leave();
  assert.deepEqual(page.messages, [{ type: 'left' }]);
});

test('a last mark still counts when the learner leaves', async () => {
  const grade = '<li class="is--complete"><span class="grade__value__earned">3</span></li>';
  const page = openPage({
    answer: ({ url }) => [200, url.endsWith('/render_grade') ? grade : '{"success": true}'],
  });
  const request = new page.page.XMLHttpRequest();
  request.open('POST', address(text, 'self_assess'));
  // The page then asks for its parts anew. Only the grade says that it is complete.
  request.onload = () => {
    page.request(address(text, 'render_peer_assessment'));
    page.request(address(text, 'render_grade'));
  };
  request.send('{}');
  page.page.wbLesson.leave();
  await settle();
  assert.equal(page.arrived.length, 2);
  assert.deepEqual(page.messages.slice(-2), [
    { type: 'completed', block: text },
    { type: 'left' },
  ]);
});

test('what the learner writes is on its way until it is saved', async () => {
  const page = openPage({ isWriting: true, answer: () => [200, '{"success": true}'] });
  page.page.onbeforeunload = () => {};
  await settle();
  assert.equal(page.answers(), 'sending');

  // The page saves it by itself after a few seconds. It stops warning first.
  page.page.onbeforeunload = null;
  page.request(address(text, 'save_submission'));
  await settle();
  assert.deepEqual(page.messages, [
    { type: 'answers', are: 'sending' },
    { type: 'answers', are: 'safe' },
  ]);
});

test('what they wrote is not saved while the server does not have it', async () => {
  let isOffline = true;
  const page = openPage({
    isWriting: true,
    answer: () => (isOffline ? [0, ''] : [200, '{"success": true}']),
  });
  page.request(address(text, 'save_submission'));
  await settle();
  assert.equal(page.answers(), 'unsent');

  // The page tries again every few seconds.
  isOffline = false;
  page.request(address(text, 'save_submission'));
  await settle();
  assert.equal(page.answers(), 'safe');
});

test('handing in what they wrote saves it too', async () => {
  let isOffline = true;
  const page = openPage({
    isWriting: true,
    answer: () => (isOffline ? [0, ''] : [200, '[true, 7, 1]']),
  });
  page.request(address(text, 'submit'));
  assert.equal(page.answers(), 'sending');
  await settle();
  assert.equal(page.answers(), 'unsent');

  isOffline = false;
  page.request(address(text, 'submit'));
  await settle();
  assert.equal(page.answers(), 'safe');
});

test('a text that the server had already cannot be lost', async () => {
  const page = openPage({
    isWriting: true,
    answer: () => [200, '[false, "ENOMULTI", "You handed this in before."]'],
  });
  page.request(address(text, 'submit'));
  await settle();
  // The page then shows the text, and no longer a field for it.
  page.page.document.querySelector = () => null;
  page.request(address(text, 'render_submission'));
  await settle();
  assert.equal(page.answers(), 'safe');
});

test('marks that the learner gives up do not keep the page', () => {
  const page = openPage();
  page.page.onbeforeunload = () => {};
  page.page.wbLesson.leave();
  assert.deepEqual(page.messages, [{ type: 'left' }]);
});

test('a page that the learner leaves is silent', () => {
  const page = openPage();
  const sound = { paused: false, pause() { this.paused = true; } };
  page.page.document.querySelectorAll = () => [sound];
  page.page.wbLesson.leave();
  assert.equal(sound.paused, true);
});

test('the app hears when an answer is not submitted yet', () => {
  const answer = field();
  const page = openPage({ fields: [answer] });
  page.fill(() => (answer.value = '42'));
  page.fill(() => (answer.value = '421'));
  assert.deepEqual(page.messages, [{ type: 'answers', are: 'unsent' }]);

  page.fill(() => (answer.value = ''));
  assert.equal(page.answers(), 'safe');
});

test('every kind of field counts as an answer', () => {
  const option = (defaultSelected) => ({ defaultSelected });
  for (const [answer, change] of [
    [field({ type: 'radio', checked: false, defaultChecked: false }), { checked: true }],
    [field({ type: 'checkbox', checked: true, defaultChecked: true }), { checked: false }],
    [field({ tagName: 'TEXTAREA', defaultValue: '\n  ', value: '\n  ' }), { value: 'Good' }],
    [
      field({ tagName: 'SELECT', selectedIndex: 0, options: [option(false), option(false)] }),
      { selectedIndex: 1 },
    ],
    [
      field({ tagName: 'SELECT', selectedIndex: 1, options: [option(false), option(true)] }),
      { selectedIndex: 0 },
    ],
  ]) {
    const page = openPage({ fields: [answer] });
    page.fill(() => {});
    assert.equal(page.answers(), 'safe', answer.type);
    page.fill(() => Object.assign(answer, change));
    assert.equal(page.answers(), 'unsent', `${answer.tagName} ${answer.type}`);
  }
});

test('what cannot be lost is not an unsubmitted answer', () => {
  for (const [why, answer] of [
    ['no attempts are left', field({ submit: 'False' })],
    ['the vote is final', field({ within: '.poll-block', submit: null, disabled: true })],
    ['only a script uses it', field({ style: { display: 'none' } })],
    ['it saves itself', field({ within: '.step--response', submit: null })],
  ]) {
    const page = openPage({ fields: [answer] });
    page.fill(() => (answer.value = '42'));
    assert.equal(page.answers(), 'safe', why);
  }
});

test('marking another learner is not lost either', () => {
  const mark = field({ within: '.step--peer-assessment', submit: null });
  const page = openPage({ fields: [mark] });
  page.fill(() => (mark.value = 'Well said'));
  assert.equal(page.answers(), 'unsent');
});

test('a file that is not uploaded yet would be lost', () => {
  const file = field({ type: 'file', within: "input[type='file']", submit: null });
  const page = openPage({ fields: [file] });
  page.fill(() => (file.value = 'C:\\fakepath\\lotus.png'));
  assert.equal(page.answers(), 'unsent');
});

test('feedback on the marks of others would be lost too', async () => {
  const feedback = field({ within: '.submission__feedback', submit: null });
  const page = openPage({ fields: [feedback], answer: () => [200, '{"success": true}'] });
  page.fill(() => (feedback.value = 'They helped me'));
  assert.equal(page.answers(), 'unsent');
  page.request(address(text, 'submit_feedback'));
  await settle();
  assert.equal(page.answers(), 'safe');
});

test('marks are not lost once the server has them', async () => {
  for (const handler of ['self_assess', 'peer_assess']) {
    const mark = field({ within: '.step--self-assessment', submit: null });
    const page = openPage({ fields: [mark], answer: () => [200, '{"success": true}'] });
    page.fill(() => (mark.value = 'Well said'));
    page.request(address(text, handler));
    // The page shows them as they were until it has asked for its parts anew.
    await settle();
    assert.equal(page.answers(), 'safe', handler);
  }
});

test('training is not done until the marks are right', async () => {
  for (const [corrections, answers] of [['{}', 'safe'], ['{"Ideas": "Good"}', 'unsent']]) {
    const mark = field({ within: '.step--student-training', submit: null });
    const page = openPage({
      fields: [mark],
      answer: () => [200, `{"success": true, "msg": "", "corrections": ${corrections}}`],
    });
    page.fill(() => (mark.value = 'Fair'));
    page.request(address(text, 'training_assess'));
    await settle();
    assert.equal(page.answers(), answers);
  }
});

test('something that was dropped is on its way too', async () => {
  for (const status of [200, 500]) {
    const page = openPage({ answer: () => [status, '{}'] });
    page.request(address(text, 'drop_item'));
    assert.equal(page.answers(), 'sending');
    await settle();
    assert.equal(page.answers(), 'safe');
  }
});

test('an answer that waits for a new sign-in is still on its way', async () => {
  let signedIn = false;
  const page = openPage({ answer: () => (signedIn ? [200, '{}'] : [403, '']) });
  page.request(address(text, 'do_attempt'));
  await settle();
  assert.equal(page.answers(), 'sending');
  signedIn = true;
  page.signedInAgain();
  await settle();
  assert.equal(page.answers(), 'safe');
});

test('what answers nothing holds nobody up', () => {
  const page = openPage();
  for (const handler of ['publish_completion', 'render_grade', 'show_answer']) {
    page.request(address(text, handler));
  }
  assert.equal(page.answers(), 'safe');
});

test('an answer on its way is not lost, unless it does not arrive', async () => {
  for (const handler of ['xmodule_handler/problem_check', 'vote', 'peer_assess']) {
    const answer = field();
    const page = openPage({ fields: [answer], answer: () => [0, ''] });
    page.fill(() => (answer.value = '42'));
    page.request(address(text, handler));
    assert.equal(page.answers(), 'sending', handler);
    await settle();
    assert.equal(page.answers(), 'unsent', handler);
  }
});

test('what the learner types while it is being saved is not saved', async () => {
  const answer = field();
  const page = openPage({ fields: [answer], answer: () => [200, '{"success": true}'] });
  page.fill(() => (answer.value = '4'));
  page.request(address(text, 'xmodule_handler/problem_save'));
  page.fill(() => (answer.value = '42'));
  await settle();
  assert.equal(page.answers(), 'unsent');
});

test('an answer is submitted once the server has graded it', async () => {
  const answer = field();
  const page = openPage({ fields: [answer], answer: () => [200, '{"success": "correct"}'] });
  page.fill(() => (answer.value = '42'));
  page.request(address(text, 'xmodule_handler/problem_check'));
  // The page then shows the problem again, with the answer that the server has.
  answer.defaultValue = '42';
  await settle();
  assert.equal(page.answers(), 'safe');
});

test('a saved answer is not lost, though the page stays as it was', async () => {
  for (const handler of ['xmodule_handler/problem_save', 'vote']) {
    const saved = field({ type: 'radio', checked: false, defaultChecked: false });
    const other = field({ block: 'another' });
    const page = openPage({ fields: [saved, other], answer: () => [200, '{"success": true}'] });
    page.fill(() => (saved.checked = true));
    page.request(address(text, handler));
    await settle();
    assert.equal(page.answers(), 'safe', handler);

    page.fill(() => (other.value = '42'));
    page.request(address(text, handler));
    await settle();
    assert.equal(page.answers(), 'unsent', handler);
  }
});

test('a refused answer is still not submitted', async () => {
  const answer = field();
  const page = openPage({
    fields: [answer],
    answer: () => [200, '{"success": "You must wait 20 seconds."}'],
  });
  page.fill(() => (answer.value = '42'));
  page.request(address(text, 'xmodule_handler/problem_check'));
  await settle();
  assert.equal(page.answers(), 'unsent');
});

test('the app hears when an answer did not reach the server', async () => {
  for (const [status, isOffline] of [[0, true], [500, false]]) {
    for (const handler of [
      'xmodule_handler/problem_check',
      'vote',
      'drop_item',
      'do_attempt',
    ]) {
      const page = openPage({ answer: () => [status, ''] });
      page.request(address(text, handler));
      await settle();
      assert.deepEqual(
        page.messages.filter((message) => message.type === 'failed'),
        [{ type: 'failed', isOffline }],
        handler,
      );
    }
  }
});

test('it hears nothing about what the learner did not do, or what the page says', async () => {
  const page = openPage({ answer: () => [0, ''] });
  for (const handler of [
    'publish_completion',
    'render_grade',
    // The page asks for this while another program works out the grade.
    'xmodule_handler/problem_get',
  ]) {
    page.request(address(text, handler));
  }
  await settle();
  assert.deepEqual(page.messages, []);
});

test('a learner can vote again after a vote was lost', async () => {
  const submitOf = (id) => ({
    disabled: true,
    closest: () => ({ dataset: { usageId: id } }),
  });
  const lost = submitOf(text);
  const final = submitOf('another');
  const page = openPage({ answer: () => [0, ''] });
  page.page.document.querySelectorAll = (parts) =>
    parts === '.poll-block button.submit' ? [lost, final] : [];
  page.request(address('another', 'xmodule_handler/problem_check'));
  await settle();
  assert.equal(final.disabled, true);

  page.request(address(text, 'vote'));
  await settle();
  assert.equal(lost.disabled, false);
  assert.equal(final.disabled, true);
});

test('sound begins at the first tap', () => {
  const page = openPage({ frame: true });
  const sound = { preload: 'none', readyState: 0 };
  const touch = Object.assign(new Event('pointerdown'), {});
  Object.defineProperty(touch, 'target', { value: { closest: () => sound } });
  page.page.document.dispatchEvent(touch);
  assert.equal(sound.preload, 'metadata');
});

test('only one recording plays at a time', () => {
  const page = openPage();
  const recording = () => ({ paused: false, pause() { this.paused = true; } });
  const [first, second] = [recording(), recording()];
  page.page.document.querySelectorAll = () => [first, second];
  const play = new Event('play');
  Object.defineProperty(play, 'target', { value: second });
  page.page.document.dispatchEvent(play);
  assert.deepEqual([first.paused, second.paused], [true, false]);
});

test('the keyboard does not hide what the learner types into', () => {
  const { page } = openPage();
  const shown = [];
  const active = (parts) => ({
    matches: (wanted) => wanted.split(', ').includes(parts),
    scrollIntoView: () => shown.push(parts),
  });
  for (const parts of ['textarea', 'body']) {
    page.document.activeElement = active(parts);
    page.dispatchEvent(new Event('resize'));
  }
  assert.deepEqual(shown, ['textarea']);
});

test('the text has the size that the app asks for', () => {
  const { page } = openPage();
  page.wbLesson.setTextSize(1.3);
  assert.equal(page.document.documentElement.style.webkitTextSizeAdjust, '130%');
});

test('the page is dark only while the app is', () => {
  const { page } = openPage();
  const dark = page.document.adoptedStyleSheets.at(-1);
  assert.equal(dark.disabled, true);
  page.wbLesson.setDark(true);
  assert.equal(dark.disabled, false);
  page.wbLesson.setDark(false);
  assert.equal(dark.disabled, true);
});

test('a frame inside the lesson says what is complete, but not that it is the page', async () => {
  const page = openPage({ frame: true });
  page.finishLoading();
  page.request(address(text, 'publish_completion'));
  await settle();
  assert.deepEqual(page.messages.map((message) => message.type), ['completed']);
});
