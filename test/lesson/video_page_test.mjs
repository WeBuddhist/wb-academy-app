// Tests our scripts in the app's own page around YouTube's player, and in the
// player's own frames. Run with:
//   node --test test/lesson/video_page_test.mjs
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import vm from 'node:vm';

const script = readFileSync(
  new URL('../../assets/video_page.js', import.meta.url),
  'utf8',
);

const frameScript = readFileSync(
  new URL('../../assets/video_frame.js', import.meta.url),
  'utf8',
);

/** The video that the app wants. */
const WANTED = 'aB3-_xYz012';

/** YouTube's names for what its player is doing, with its numbers. */
const [UNSTARTED, ENDED, PLAYING, PAUSED, BUFFERING] = [-1, 0, 1, 2, 3];

/**
 * The page, with a stand-in for YouTube's player. Without `arrives`, YouTube's
 * own script isn't there yet.
 */
function openPage({ start = 0, plays = true, arrives = true } = {}) {
  const messages = [];
  const did = [];
  const clocks = new Set();
  const youTube = { state: UNSTARTED, at: 0, length: 0, id: WANTED };

  class Player {
    constructor(place, wanted) {
      Object.assign(youTube, { place, wanted });
    }

    getPlayerState = () => youTube.state;
    // YouTube has no number yet while it loads the video.
    getCurrentTime = () => youTube.at || undefined;
    getDuration = () => youTube.length;
    getVideoData = () => ({ video_id: youTube.id });
    pauseVideo = () => did.push('pause');
    playVideo = () => did.push('play');
    seekTo = (seconds, alsoUnloaded) => did.push(['seek', seconds, alsoUnloaded]);
    loadVideoById = (id, start) => did.push(['load', id, start]);
  }

  const page = {
    YT: { Player },
    WbVideo: { postMessage: (message) => messages.push(JSON.parse(message)) },
    location: { origin: 'https://org.webuddhist.academy.staging' },
    setInterval(run) {
      clocks.add(run);
      return run;
    },
    clearInterval: (run) => clocks.delete(run),
  };
  let onChange;
  page.document = {
    hidden: false,
    addEventListener(event, run) {
      assert.equal(event, 'visibilitychange');
      onChange = run;
    },
  };
  page.window = page;
  vm.createContext(page);
  const wanted = JSON.stringify({ id: WANTED, start, plays, language: 'bo' });
  vm.runInContext(
    `const wanted = ${wanted};\n${script}\nwindow.app = wbVideo;`,
    page,
  );
  if (arrives) page.onYouTubeIframeAPIReady();

  return {
    youTube,
    did,
    app: page.app,
    /** The messages since the last call. */
    heard: () => messages.splice(0),
    /** The player does something else from now on. */
    become(state, { at = youTube.at, length = youTube.length } = {}) {
      Object.assign(youTube, { state, at, length });
      youTube.wanted.events.onStateChange({ data: state });
    },
    /** The phone shows the page, or doesn't. */
    show(isShown) {
      page.document.hidden = !isShown;
      onChange();
    },
    /** A moment passes. */
    tick: () => [...clocks].forEach((run) => run()),
  };
}

/** The script that runs in each frame, with a video in it. */
function openFrame({ app = true } = {}) {
  const messages = [];
  const listeners = {};
  const page = {
    document: {
      addEventListener(event, run, onTheWay) {
        assert.ok(onTheWay, 'The events of a video don’t come back up');
        listeners[event] = run;
      },
    },
  };
  if (app) {
    page.WbVideo = { postMessage: (it) => messages.push(JSON.parse(it)) };
  }
  page.window = page;
  vm.runInContext(frameScript, vm.createContext(page));
  return {
    messages,
    tell: (event, video) => listeners[event]({ target: video }),
  };
}

const playback = (is, position, duration) => ({
  type: 'playback',
  is,
  position,
  duration,
});

test('plays the video by itself, in its place, from where the learner was', () => {
  const { youTube } = openPage({ start: 61.8 });
  assert.equal(youTube.place, 'video');
  assert.equal(youTube.wanted.videoId, 'aB3-_xYz012');
  assert.equal(youTube.wanted.host, 'https://www.youtube-nocookie.com');
  const { autoplay, playsinline, start, hl, origin } = youTube.wanted.playerVars;
  assert.deepEqual(
    { autoplay, playsinline, start, hl, origin },
    {
      autoplay: 1,
      playsinline: 1,
      // YouTube takes only whole seconds.
      start: 61,
      hl: 'bo',
      origin: 'https://org.webuddhist.academy.staging',
    },
  );
});

test('says when the player is there', () => {
  const { youTube, heard } = openPage();
  assert.deepEqual(heard(), []);
  youTube.wanted.events.onReady();
  assert.deepEqual(heard(), [{ type: 'ready' }]);
});

test('says how far the video is, for as long as it plays', () => {
  const { become, tick, heard, youTube } = openPage();
  become(BUFFERING);
  // It waits for the internet, and goes on by itself.
  assert.deepEqual(heard(), [playback('waiting', 0, 0)]);
  become(PLAYING, { at: 1, length: 90 });
  youTube.at = 1.25;
  tick();
  assert.deepEqual(heard(), [playback('playing', 1, 90), playback('playing', 1.25, 90)]);

  become(PAUSED, { at: 2 });
  tick();
  assert.deepEqual(heard(), [playback('paused', 2, 90)]);

  become(PLAYING);
  become(PLAYING);
  heard();
  tick();
  assert.equal(heard().length, 1);

  become(ENDED, { at: 90 });
  tick();
  assert.deepEqual(heard(), [playback('ended', 90, 90)]);
});

test('doesn’t start by itself if the learner had stopped it', () => {
  const { youTube } = openPage({ start: 61.8, plays: false });
  assert.equal(youTube.wanted.playerVars.autoplay, 0);
});

test('doesn’t take an advertisement for the video', () => {
  const { become, heard } = openPage({ start: 61.8 });
  become(PLAYING, { at: 14, length: 15 });
  assert.deepEqual(heard(), [playback('playing', 61.8, 0)]);
  become(PLAYING, { at: 61, length: 90 });
  become(PAUSED, { at: 5 });
  assert.deepEqual(heard(), [
    playback('playing', 61, 90),
    playback('paused', 5, 90),
  ]);

  // Going back to a line of the transcript counts at once.
  const other = openPage({ start: 61.8 });
  other.app.seek(5);
  other.become(PLAYING, { at: 5, length: 90 });
  assert.deepEqual(other.heard(), [playback('playing', 5, 90)]);
});

test('says nothing about another video that YouTube suggested', () => {
  const { become, tick, heard, youTube } = openPage();
  become(ENDED, { at: 90, length: 90 });
  heard();
  youTube.id = 'another-one';
  become(PLAYING, { at: 280, length: 300 });
  tick();
  assert.deepEqual(heard(), []);
});

test('says why the video doesn’t play', () => {
  const { youTube, heard, app } = openPage();
  for (const [code, why] of [
    [100, 'notAllowed'],
    [101, 'notAllowed'],
    [150, 'notAllowed'],
    [5, 'other'],
    [153, 'other'],
  ]) {
    youTube.wanted.events.onError({ data: code });
    assert.deepEqual(heard(), [{ type: 'failed', why }], `${code}`);
  }
  app.isOffline();
  assert.deepEqual(heard(), [{ type: 'failed', why: 'offline' }]);
});

test('says nothing more once the video doesn’t play', () => {
  const { become, youTube, heard, tick } = openPage();
  become(PLAYING, { at: 1, length: 90 });
  youTube.wanted.events.onError({ data: 5 });
  heard();
  tick();
  assert.deepEqual(heard(), []);
});

test('goes where the app says, and plays from there', () => {
  const { app, did } = openPage();
  app.seek(12.5);
  app.pause();
  assert.deepEqual(did, [['seek', 12.5, true], 'play', 'pause']);
});

test('goes back to the video from another one that YouTube suggested', () => {
  const { app, did, become, heard, youTube } = openPage();
  become(ENDED, { at: 90, length: 90 });
  youTube.id = 'another-one';
  become(PLAYING, { at: 5, length: 300 });
  heard();
  app.seek(12.5);
  // That also plays it.
  assert.deepEqual(did, [['load', WANTED, 12.5]]);

  youTube.id = WANTED;
  become(PLAYING, { at: 12.5, length: 90 });
  assert.deepEqual(heard(), [playback('playing', 12.5, 90)]);
});

test('goes on after Android hid the page on the way to full screen', () => {
  const { app, did, show } = openPage();
  app.goOn();
  show(false);
  assert.deepEqual(did, []);
  show(true);
  assert.deepEqual(did, ['play']);
  // Only then.
  show(false);
  show(true);
  assert.deepEqual(did, ['play']);
});

test('doesn’t go on if the learner left the app', () => {
  const { app, did, show } = openPage();
  show(false);
  app.pause();
  show(true);
  assert.deepEqual(did, ['pause']);

  // Also if Android never hid the page before.
  app.goOn();
  show(false);
  app.pause();
  show(true);
  assert.deepEqual(did, ['pause', 'pause']);
});

test('can wait for the player', () => {
  const { app, did, show } = openPage({ arrives: false });
  app.pause();
  app.seek(3);
  app.goOn();
  show(true);
  assert.deepEqual(did, []);
});

test('says whether the video is upright', () => {
  const { tell, messages } = openFrame();
  tell('loadedmetadata', { videoWidth: 1920, videoHeight: 1080 });
  tell('loadedmetadata', { videoWidth: 1080, videoHeight: 1920 });
  // Only sound.
  tell('loadedmetadata', { videoWidth: 0, videoHeight: 0 });
  assert.deepEqual(messages, [
    { type: 'shape', isUpright: false },
    { type: 'shape', isUpright: true },
  ]);
  openFrame({ app: false }).tell('loadedmetadata', {
    videoWidth: 1920,
    videoHeight: 1080,
  });
});

test('ends the small window of an iPhone', () => {
  const { tell } = openFrame();
  const went = [];
  const video = (mode) => ({
    webkitPresentationMode: mode,
    webkitSetPresentationMode: (to) => went.push([mode, to]),
  });
  for (const mode of ['inline', 'fullscreen', 'picture-in-picture']) {
    tell('webkitpresentationmodechanged', video(mode));
  }
  assert.deepEqual(went, [['picture-in-picture', 'inline']]);
});
