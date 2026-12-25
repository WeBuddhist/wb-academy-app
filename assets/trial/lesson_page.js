// Runs inside a lesson page, before the page's own scripts when it can.
//
// - Tells the app about each request a lesson makes, and whether the server
//   counted the lesson as complete.
// - When the web sign-in is lost, holds the failed request, asks the app to
//   sign in again, and repeats it. The page never sees the failure.
//
// Tested by test/trial/lesson_page_test.mjs.
(function () {
  if (window.wbLesson) return;

  // How long a held request waits for the app before it is repeated anyway.
  const PATIENCE_MS = 15000;

  const REQUEST_OF_A_LESSON =
    /^[^?]*\/courses\/[^/]+\/xblock\/([^/]+)\/handler\/([^?]+?)\/?(?:\?.*)?$/;

  // The server's own rule for each request that can complete a lesson. One
  // case can't be seen from here: a written assignment worth no points shows a
  // final grade, but the server never stores it as complete.
  const COMPLETES = {
    publish_completion: () => true,
    'xmodule_handler/problem_check': (answer) =>
      ['correct', 'incorrect', 'submitted'].includes(JSON.parse(answer).success),
    render_grade: (answer) => answer.includes('is--complete'),
    do_attempt: () => true,
    drop_item: (answer) => 'finished' in JSON.parse(answer),
    vote: (answer) => JSON.parse(answer).success === true,
  };

  const tellApp = (message) => window.WbLesson.postMessage(JSON.stringify(message));

  function completes(handler, request) {
    if (request.status !== 200 || !(handler in COMPLETES)) return false;
    try {
      return COMPLETES[handler](request.responseText);
    } catch (_) {
      return false;
    }
  }

  // Requests held until the app has signed in again, as functions that repeat them.
  let held = new Set();

  function hold(repeat) {
    held.add(repeat);
    setTimeout(() => {
      if (held.delete(repeat)) repeat();
    }, PATIENCE_MS);
    if (held.size === 1) tellApp({ type: 'signedOut' });
  }

  window.wbLesson = {
    /** The app calls this once the page has a new web sign-in. */
    signedInAgain() {
      const requests = held;
      held = new Set();
      requests.forEach((repeat) => repeat());
    },
  };

  const { open, setRequestHeader, send } = XMLHttpRequest.prototype;
  const calls = new WeakMap();

  XMLHttpRequest.prototype.open = function (method, url, async = true) {
    // Listening before the page does is what lets us hide a failure from it.
    if (!calls.has(this)) {
      for (const event of ['readystatechange', 'load', 'loadend']) {
        this.addEventListener(event, onAnswer);
      }
    }
    const [, block, handler] = REQUEST_OF_A_LESSON.exec(url) ?? [];
    calls.set(this, {
      opened: arguments,
      headers: [],
      block: block && decodeURIComponent(block),
      handler,
      canRepeat: async,
      repeated: false,
    });
    return open.apply(this, arguments);
  };

  XMLHttpRequest.prototype.setRequestHeader = function () {
    calls.get(this)?.headers.push(arguments);
    return setRequestHeader.apply(this, arguments);
  };

  XMLHttpRequest.prototype.send = function (body) {
    const call = calls.get(this);
    if (call) call.body = body;
    return send.apply(this, arguments);
  };

  function onAnswer(event) {
    const request = event.target;
    const call = calls.get(request);
    if (!call.handler || request.readyState !== 4) return;

    const signedOut = request.status === 401 || request.status === 403;
    if (signedOut && call.canRepeat && !call.repeated) {
      event.stopImmediatePropagation();
      if (event.type === 'loadend') hold(() => repeat(request, call));
      return;
    }
    if (event.type === 'load') {
      tellApp({
        type: 'request',
        block: call.block,
        handler: call.handler,
        status: request.status,
        completes: completes(call.handler, request),
        repeated: call.repeated,
      });
    }
  }

  function repeat(request, call) {
    call.repeated = true;
    open.apply(request, call.opened);
    call.headers.forEach((header) => setRequestHeader.apply(request, header));
    send.call(request, call.body);
  }

  if (window !== window.parent) return;

  // The same dark mode as the current iPhone app: invert the page, then put
  // pictures and videos back.
  const dark = new CSSStyleSheet();
  dark.replaceSync(`
    @media (prefers-color-scheme: dark) {
      html { filter: invert(100%) hue-rotate(180deg); background: transparent !important; }
      body { background: transparent !important; }
      img, video, iframe { filter: invert(100%) hue-rotate(180deg) !important; }
    }`);
  document.adoptedStyleSheets = [...document.adoptedStyleSheets, dark];

  // Whether the script got here before the page's own content.
  const early = document.body === null;
  const describePage = () =>
    tellApp({
      type: 'page',
      isLesson: document.getElementById('course-content') !== null,
      early,
    });
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', describePage);
  } else {
    describePage();
  }
})();
