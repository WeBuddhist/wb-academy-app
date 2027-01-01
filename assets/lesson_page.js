// Runs inside a lesson page, before the page's own scripts when it can.
//
// - Tells the app when the server counted something on the page as complete.
// - When the web sign-in is lost, holds the failed request, asks the app to
//   sign in again, and repeats it. The page never sees the failure.
// - When the learner leaves the page, tells the app once nothing is on its way
//   to the server any more.
// - Tells the app whether what the learner filled in is safe, on its way to the
//   server, or would be lost if they left, and when something they sent didn't
//   reach the server.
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

  // What the app has to know about the requests of the pages:
  // - completes: whether the server's answer says that the lesson is complete, by
  //   the server's own rule.
  // - sendsAnswer: it is how the learner answers the lesson.
  // - keeps: whether the server now has what they filled in, though the page goes
  //   on showing it as new.
  // - savesText: the same for the text of a written assignment.
  // - failsSilently: the learner did it, and the page doesn't say if it fails.
  const REQUESTS = {
    publish_completion: { completes: () => true },

    'xmodule_handler/problem_check': {
      completes: (answer) =>
        ['correct', 'incorrect', 'submitted'].includes(JSON.parse(answer).success),
      sendsAnswer: true,
      failsSilently: true,
    },
    'xmodule_handler/problem_save': {
      sendsAnswer: true,
      keeps: succeeds,
      failsSilently: true,
    },
    'xmodule_handler/problem_reset': { failsSilently: true },
    'xmodule_handler/problem_show': { failsSilently: true },

    vote: {
      completes: succeeds,
      sendsAnswer: true,
      keeps: succeeds,
      failsSilently: true,
    },

    // Drag and drop.
    drop_item: {
      completes: (answer) => 'finished' in JSON.parse(answer),
      sendsAnswer: true,
      failsSilently: true,
    },
    do_attempt: { completes: () => true, sendsAnswer: true, failsSilently: true },
    reset: { failsSilently: true },
    show_answer: { failsSilently: true },

    // Written assignments.
    save_submission: { sendsAnswer: true, savesText: succeeds },
    submit: {
      sendsAnswer: true,
      savesText: (answer) => JSON.parse(answer)[0] === true,
    },
    training_assess: {
      sendsAnswer: true,
      keeps: (answer) =>
        succeeds(answer) && Object.keys(JSON.parse(answer).corrections).length === 0,
    },
    peer_assess: { sendsAnswer: true, keeps: succeeds },
    self_assess: { sendsAnswer: true, keeps: succeeds },
    submit_feedback: { sendsAnswer: true, keeps: succeeds, failsSilently: true },
    render_grade: {
      // One that is worth no points also has a final grade, but without points.
      // The server never stores it as complete.
      completes: (answer) =>
        answer.includes('is--complete') && answer.includes('grade__value__earned'),
    },
  };

  // The parts of a page where the learner fills in something that is gone if they
  // leave before they submit it: problems, polls and surveys, marking what
  // someone wrote, feedback on such marks, and choosing a file.
  const ANSWERS = [
    '.problems-wrapper',
    '.poll-block',
    '.step--student-training',
    '.step--peer-assessment',
    '.step--self-assessment',
    '.submission__feedback',
    "input[type='file']",
  ].join(', ');

  const tellApp = (message) => window.WbLesson.postMessage(JSON.stringify(message));

  /** Whether the answer to `request` fits `rule`. */
  function fits(rule, request) {
    if (request.status !== 200 || !rule) return false;
    try {
      return rule(request.responseText);
    } catch (_) {
      return false;
    }
  }

  // How many of the lesson's requests have no answer yet.
  let waiting = 0;
  let isLeaving = false;

  function tellIfLeft() {
    if (isLeaving && waiting === 0) tellApp({ type: 'left' });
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
     * The app calls this when the learner leaves the page. From then on it sends
     * nothing new: a text would count itself as read, though nobody sees it. It
     * may still ask for the grade, which can come from the last mark they gave.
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
      rules: REQUESTS[handler] ?? {},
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
      if (isLeaving && call.handler !== 'render_grade') return;
      waiting++;
      call.body = body;
      if (call.rules.sendsAnswer) {
        call.answers = answersIn(call.block);
        sending.add(call);
        tellAnswers();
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
    const { completes, keeps, savesText, failsSilently } = call.rules;
    if (event.type === 'load' && fits(completes, request)) {
      tellApp({ type: 'completed', block: call.block });
    }
    // The page has done its part by now.
    if (event.type === 'loadend') {
      sending.delete(call);
      if (fits(keeps, request)) keep(call.answers);
      if (savesText) isTextUnsaved = !fits(savesText, request);
      if (request.status !== 200 && failsSilently) {
        tellApp({ type: 'failed', isOffline: request.status === 0 });
      }
      if (request.status !== 200 && call.handler === 'vote') letVoteAgain(call.block);
      tellAnswers();
      waiting--;
      tellIfLeft();
    }
  }

  /** The poll called `block` would wait for its answer for ever. */
  function letVoteAgain(block) {
    document.querySelectorAll('.poll-block button.submit').forEach((submit) => {
      if (isIn(block, submit)) submit.disabled = false;
    });
  }

  function repeat(request, call) {
    call.repeated = true;
    open.apply(request, call.opened);
    call.headers.forEach((header) => setRequestHeader.apply(request, header));
    send.call(request, call.body);
  }

  /** Whether `part` of the page belongs to the block called `block`. */
  const isIn = (block, part) =>
    part.closest('[data-usage-id]')?.dataset.usageId === block;

  // What the app knows about the answers on the page.
  let told = 'safe';

  // The requests on their way that send answers.
  const sending = new Set();

  // Whether the server didn't take the text of a written assignment. The page
  // tries again every few seconds.
  let isTextUnsaved = false;

  /** Whether there is a written assignment that the learner can still write. */
  const isWriting = () => document.querySelector('.step--response textarea') !== null;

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

  /** What would happen to the learner's answers if they left now. */
  function answersAre() {
    const isUnsent = answerFields().some(
      (field) => isChanged(field) && canSubmit(field) && !isOnItsWay(field),
    );
    if (isUnsent || (isTextUnsaved && isWriting())) return 'unsent';
    // The page warns whoever leaves until it has saved what they wrote, which it
    // does by itself within seconds.
    const isSavedSoon = Boolean(window.onbeforeunload) && isWriting();
    return sending.size > 0 || isSavedSoon ? 'sending' : 'safe';
  }

  function tellAnswers() {
    const are = answersAre();
    if (are === told) return;
    told = are;
    tellApp({ type: 'answers', are });
  }

  /** What is filled in in `block` now. */
  const answersIn = (block) =>
    answerFields()
      .filter((field) => isIn(block, field))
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

  document.addEventListener('input', tellAnswers);
  document.addEventListener('change', tellAnswers);

  // No event says that the page begins or stops to warn whoever leaves. It stops
  // just before it saves, so this looks again once the page has done both.
  const warning = Object.getOwnPropertyDescriptor(window, 'onbeforeunload');
  if (warning?.set && warning.configurable) {
    Object.defineProperty(window, 'onbeforeunload', {
      ...warning,
      set(warn) {
        warning.set.call(window, warn);
        queueMicrotask(tellAnswers);
      },
    });
  }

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
