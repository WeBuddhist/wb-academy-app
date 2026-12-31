// Runs inside a lesson page, before the page's own scripts when it can.
//
// - Tells the app when the server counted something on the page as complete.
// - When the web sign-in is lost, holds the failed request, asks the app to
//   sign in again, and repeats it. The page never sees the failure.
// - When the learner leaves the page, tells the app once nothing is on its way
//   to the server any more.
// - Tells the app when the learner filled in something that isn't submitted
//   yet, and when something they sent didn't reach the server.
// - Shows the page dark if the app is, and mends what looks or sounds wrong on a
//   phone.
//
// The app's side is lib/lesson/lesson_view_cubit.dart. Tested by
// test/lesson/lesson_page_test.mjs.
(function () {
  if (window.wbLesson) return;

  // How long a held request waits for the app before it is repeated anyway.
  const PATIENCE_MS = 15000;

  const REQUEST_OF_A_LESSON =
    /^[^?]*\/courses\/[^/]+\/xblock\/([^/]+)\/handler\/([^?]+?)\/?(?:\?.*)?$/;

  const succeeds = (answer) => JSON.parse(answer).success === true;

  // The server's own rule for each request that can complete a lesson.
  const COMPLETES = {
    publish_completion: () => true,
    'xmodule_handler/problem_check': (answer) =>
      ['correct', 'incorrect', 'submitted'].includes(JSON.parse(answer).success),
    // One that is worth no points also has a final grade, but without points. The
    // server never stores it as complete.
    render_grade: (answer) =>
      answer.includes('is--complete') && answer.includes('grade__value__earned'),
    do_attempt: () => true,
    drop_item: (answer) => 'finished' in JSON.parse(answer),
    vote: succeeds,
  };

  // The requests after which the server has what the learner filled in, though
  // the page doesn't show it anew.
  const KEEPS = {
    'xmodule_handler/problem_save': succeeds,
    vote: succeeds,
  };

  // The same for the text of a written assignment, which the page saves by itself.
  const SAVES_TEXT = {
    save_submission: succeeds,
    submit: (answer) => JSON.parse(answer)[0] === true,
  };

  // The requests that send what the learner filled in.
  const SENDS_ANSWERS =
    /^(xmodule_handler\/problem_(check|save)|vote|(peer|self|training)_assess)$/;

  // What the learner does whose failure the page itself says nothing about.
  const FAILS_SILENTLY =
    /^(xmodule_handler\/problem_\w+|vote|drop_item|do_attempt|reset|show_answer)$/;

  // The parts of a page where the learner fills in something that is gone if they
  // leave before they submit it: problems, polls and surveys, marking what
  // someone wrote, and choosing a file.
  const ANSWERS = [
    '.problems-wrapper',
    '.poll-block',
    '.step--student-training',
    '.step--peer-assessment',
    '.step--self-assessment',
    "input[type='file']",
  ].join(', ');

  const tellApp = (message) => window.WbLesson.postMessage(JSON.stringify(message));

  /** Whether the answer to `request` fits the rule for its `handler`. */
  function fits(rules, handler, request) {
    if (request.status !== 200 || !(handler in rules)) return false;
    try {
      return rules[handler](request.responseText);
    } catch (_) {
      return false;
    }
  }

  // How many of the lesson's requests have no answer yet.
  let waiting = 0;
  let isLeaving = false;

  // Whether the server didn't take the text of a written assignment. The page
  // tries again every few seconds.
  let isTextUnsaved = false;

  function tellIfLeft() {
    // The page sets this while something would be lost. A text is saved within
    // seconds, but marks for what someone wrote are not.
    const isSaving =
      Boolean(window.onbeforeunload) &&
      document.querySelector('.step--response textarea') !== null;
    if (isLeaving && waiting === 0 && !isSaving && !isTextUnsaved) {
      tellApp({ type: 'left' });
    }
  }

  // Requests held until the app has signed in again, as functions that repeat
  // them.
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

    /**
     * The app calls this when the learner leaves the page. From then on it only
     * saves what they wrote: a text would count itself as read, though nobody
     * sees it.
     */
    leave() {
      isLeaving = true;
      document.querySelectorAll('audio, video').forEach((recording) => recording.pause());
      tellIfLeft();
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
    if (call?.handler) {
      if (isLeaving && call.handler !== 'save_submission') return;
      waiting++;
      call.body = body;
      if (SENDS_ANSWERS.test(call.handler)) {
        call.answers = answersIn(call.block);
        sending.add(call);
        checkUnsent();
      }
    }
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
    if (event.type === 'load' && fits(COMPLETES, call.handler, request)) {
      tellApp({ type: 'completed', block: call.block });
    }
    // The page has done its part by now.
    if (event.type === 'loadend') {
      sending.delete(call);
      if (fits(KEEPS, call.handler, request)) keep(call.answers);
      if (fits(SAVES_TEXT, call.handler, request)) isTextUnsaved = false;
      else if (call.handler === 'save_submission') isTextUnsaved = true;
      if (request.status !== 200 && FAILS_SILENTLY.test(call.handler)) {
        tellApp({ type: 'failed', isOffline: request.status === 0 });
        // A poll waits for its answer for ever.
        document
          .querySelectorAll('.poll-block button.submit')
          .forEach((button) => (button.disabled = false));
      }
      checkUnsent();
      waiting--;
      tellIfLeft();
    }
  }

  function repeat(request, call) {
    call.repeated = true;
    open.apply(request, call.opened);
    call.headers.forEach((header) => setRequestHeader.apply(request, header));
    send.call(request, call.body);
  }

  // Whether the learner filled in something that the server doesn't have.
  let hasUnsent = false;

  // The requests on their way that send answers. What they send isn't lost.
  const sending = new Set();

  /** Where the learner can fill in something, in the parts for answers. */
  const answerFields = () =>
    [...document.querySelectorAll('input, select, textarea')].filter((field) =>
      field.closest(ANSWERS),
    );

  /** Whether `field` has something else than when the server made it. */
  function isChanged(field) {
    if (field.type === 'checkbox' || field.type === 'radio') {
      return field.checked !== field.defaultChecked;
    }
    if (field.tagName === 'SELECT') {
      const chosen = [...field.options].findIndex((option) => option.defaultSelected);
      return field.selectedIndex !== Math.max(chosen, 0);
    }
    return field.value.trim() !== field.defaultValue.trim();
  }

  /** Whether the learner can still submit `field`, and see it themselves. */
  function canSubmit(field) {
    const problem = field.closest('.problems-wrapper');
    const submit = problem && problem.querySelector('.submit');
    return (
      !field.disabled &&
      field.style.display !== 'none' &&
      submit?.dataset.shouldEnableSubmitButton !== 'False'
    );
  }

  const isOnItsWay = (field) =>
    [...sending].some((call) => call.answers.some((answer) => answer.field === field));

  function checkUnsent() {
    const isUnsent =
      isTextUnsaved ||
      answerFields().some(
        (field) => isChanged(field) && canSubmit(field) && !isOnItsWay(field),
      );
    if (isUnsent === hasUnsent) return;
    hasUnsent = isUnsent;
    tellApp({ type: 'unsent', isUnsent });
  }

  /** What is filled in in `block` now. */
  const answersIn = (block) =>
    answerFields()
      .filter((field) => field.closest('[data-usage-id]')?.dataset.usageId === block)
      .map((field) => ({
        field,
        checked: field.checked,
        value: field.value,
        chosen: field.selectedIndex,
      }));

  /** The server has these `answers` now. */
  function keep(answers) {
    for (const { field, checked, value, chosen } of answers) {
      field.defaultChecked = checked;
      field.defaultValue = value;
      [...(field.options ?? [])].forEach((option, i) => {
        option.defaultSelected = i === chosen;
      });
    }
  }

  document.addEventListener('input', checkUnsent);
  document.addEventListener('change', checkUnsent);

  // An iPhone never begins to load a recording that says it shouldn't be loaded
  // early, not even when someone presses play.
  function loadBeginning(recording) {
    if (recording.preload === 'none' && recording.readyState === 0) {
      recording.preload = 'metadata';
    }
  }
  // This also gives a sound its length. A video would load too much for that.
  document.addEventListener('DOMContentLoaded', () =>
    document.querySelectorAll('audio').forEach(loadBeginning),
  );
  for (const touch of ['touchstart', 'pointerdown', 'click']) {
    document.addEventListener(
      touch,
      (event) => {
        const recording = event.target.closest?.('audio, video');
        if (recording) loadBeginning(recording);
      },
      { capture: true, passive: true },
    );
  }

  // Only one recording plays at a time.
  document.addEventListener(
    'play',
    (event) => {
      for (const recording of document.querySelectorAll('audio, video')) {
        if (recording !== event.target && !recording.paused) recording.pause();
      }
    },
    { capture: true },
  );

  if (window !== window.parent) return;

  // The keyboard makes the page smaller, and Android leaves what the learner
  // types into below it until they type.
  window.addEventListener('resize', () => {
    const field = document.activeElement;
    if (field?.matches('input, textarea')) field.scrollIntoView({ block: 'nearest' });
  });

  // What Open edX's pages get wrong on a phone. A survey, and the button to choose
  // files on an iPhone, are wider than the screen. While someone drags something,
  // text gets marked, and a phone that is pressed for longer begins to drag in
  // its own way, so nothing gets dropped.
  const mended = new CSSStyleSheet();
  mended.replaceSync(`
    .survey-table:not(.poll-results) .survey-option .visible-mobile-only {
      width: calc(100% - 21px) !important;
    }
    .survey-percentage .percentage { width: 54px !important; }
    input[type='file'] { max-width: 100%; }
    .xblock--drag-and-drop .drag-container {
      -webkit-user-select: none !important;
      user-select: none !important;
    }
    .xblock--drag-and-drop .option { -webkit-user-drag: none !important; }`);

  // The same dark mode as the native iPhone app: invert the page, then put
  // pictures and videos back.
  const dark = new CSSStyleSheet();
  dark.replaceSync(`
    html { filter: invert(100%) hue-rotate(180deg); background: transparent !important; }
    body { background: transparent !important; }
    img, video, iframe { filter: invert(100%) hue-rotate(180deg) !important; }`);
  dark.disabled = true;
  document.adoptedStyleSheets = [...document.adoptedStyleSheets, mended, dark];

  /** The app calls this for its own theme, which can differ from the phone's. */
  window.wbLesson.setDark = (isDark) => {
    dark.disabled = !isDark;
  };

  /** The app calls this on an iPhone. Android sizes the text by itself. */
  window.wbLesson.setTextSize = (scale) => {
    document.documentElement.style.webkitTextSizeAdjust = `${Math.round(scale * 100)}%`;
  };

  const describePage = () =>
    tellApp({
      type: 'page',
      isLesson: document.getElementById('course-content') !== null,
    });
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', describePage);
  } else {
    describePage();
  }
})();
