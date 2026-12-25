// Tests the script the app adds to a lesson page. Run with:
//   node --test test/trial/lesson_page_test.mjs
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import vm from 'node:vm';

const script = readFileSync(
  new URL('../../assets/trial/lesson_page.js', import.meta.url),
  'utf8',
);

const text = 'block-v1:WBA+T1+2026+type@html+block@text';
const address = (block, handler) =>
  `/courses/course-v1:WBA+T1+2026/xblock/${block}/handler/${handler}`;

/**
 * A lesson page with the script in it. `answer` plays the server: it gets each
 * request that arrives, and returns the status and body to answer with.
 */
function openPage({ answer = () => [200, '{}'], frame = false, isLesson = true } = {}) {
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
  const page = {
    XMLHttpRequest,
    console,
    setTimeout: (run) => timers.push(run),
    WbLesson: { postMessage: (message) => messages.push(JSON.parse(message)) },
    document: Object.assign(new EventTarget(), {
      readyState: 'loading',
      body: null,
      getElementById: (id) => (id === 'course-content' && isLesson ? {} : null),
      adoptedStyleSheets: [],
    }),
    CSSStyleSheet: class {
      replaceSync() {}
    },
  };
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
    requests: () => messages.filter((message) => message.type === 'request'),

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

const settle = () => new Promise((resolve) => setImmediate(resolve));

/** Whether one answered request makes the lesson complete. */
async function completes(handler, body, status = 200) {
  const page = openPage({ answer: () => [status, body] });
  page.request(address(text, handler));
  await settle();
  const [message] = page.requests();
  return message?.completes ?? false;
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
  const graded = '<li class="step--grade is--complete is--showing">';
  assert.equal(await completes('render_grade', graded), true);
  assert.equal(await completes('render_grade', '<li class="step--grade">'), false);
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

test('a report names the lesson that made the request', async () => {
  const page = openPage();
  page.request(address(encodeURIComponent(text), 'publish_completion') + '?x=1');
  await settle();
  assert.deepEqual(page.requests(), [
    {
      type: 'request',
      block: text,
      handler: 'publish_completion',
      status: 200,
      completes: true,
      repeated: false,
    },
  ]);
});

test('requests that are not about a lesson are ignored', async () => {
  const page = openPage();
  page.request('/event');
  page.request('https://example.org/publish_completion');
  await settle();
  assert.deepEqual(page.requests(), []);
});

test('adding the script twice reports each request once', async () => {
  const page = openPage();
  page.addScriptAgain();
  page.request(address(text, 'publish_completion'));
  await settle();
  assert.equal(page.requests().length, 1);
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
  const [report] = page.requests();
  assert.equal(report.completes, true);
  assert.equal(report.repeated, true);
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
  assert.equal(page.requests()[0].completes, false);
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
  assert.equal(page.requests().length, 2);
});

test('a page that waits for its answer is never held up', () => {
  const page = openPage({ answer: () => [403, 'Unauthenticated'] });
  const heard = page.request(address(text, 'x'), { async: false });
  assert.deepEqual(heard, ['ready 403', 'load 403 Unauthenticated', 'end']);
});

test('the page says whether it is a lesson', () => {
  const lesson = openPage();
  lesson.finishLoading();
  assert.deepEqual(lesson.messages, [{ type: 'page', isLesson: true, early: true }]);

  const notFound = openPage({ isLesson: false });
  notFound.finishLoading();
  assert.equal(notFound.messages[0].isLesson, false);
});

test('a frame inside the lesson reports requests, but not itself as the page', async () => {
  const page = openPage({ frame: true });
  page.finishLoading();
  page.request(address(text, 'publish_completion'));
  await settle();
  assert.deepEqual(page.messages.map((message) => message.type), ['request']);
});
