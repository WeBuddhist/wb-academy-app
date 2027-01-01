// Runs in the app's own small page around YouTube's player. The page says first
// which video is `wanted`, and loads YouTube's script after this one.
//
// - Plays the video from where the learner stopped.
// - Tells the app how far it is, when it ends, and why it doesn't play.
// - Does what the app asks for, such as going to a line of the transcript.
//
// YouTube's rules: nothing may lie over its player, and the page must say which
// app this is. It does so with its address.
//
// The app's side is lib/video/video_cubit.dart. Tested by
// test/lesson/video_page_test.mjs.
const wbVideo = (() => {
  // How often the app hears how far a playing video is.
  const EACH_MS = 250;

  const say = (message) => WbVideo.postMessage(JSON.stringify(message));

  // YouTube's numbers.
  const ENDED = 0;
  const PLAYING = 1;
  const BUFFERING = 3;
  const DOING = { [ENDED]: 'ended', [PLAYING]: 'playing', [BUFFERING]: 'waiting' };
  // It was removed, or its owner only allows it on YouTube. YouTube doesn't
  // always tell the two apart.
  const NOT_ALLOWED = [100, 101, 150];

  let player;
  let clock;

  // Whether the player has gone to where the learner stopped. Before that, such
  // as during an advertisement, its numbers can be about something else.
  let hasBegun = false;

  // Afterwards YouTube can play another one here, if the learner chooses it.
  const isAnother = () => {
    const { video_id: id } = player?.getVideoData?.() ?? {};
    return id && id !== wanted.id;
  };

  const report = () => {
    if (isAnother()) return;
    const at = player.getCurrentTime() || 0;
    hasBegun ||= at >= Math.floor(wanted.start);
    say({
      type: 'playback',
      is: DOING[player.getPlayerState()] ?? 'paused',
      position: hasBegun ? at : wanted.start,
      duration: (hasBegun && player.getDuration()) || 0,
    });
  };

  // Whether the video goes on once the phone shows the page again.
  let goesOn = false;
  document.addEventListener('visibilitychange', () => {
    if (document.hidden || !goesOn) return;
    goesOn = false;
    player?.playVideo?.();
  });

  // YouTube's script calls this when it is there.
  window.onYouTubeIframeAPIReady = () => {
    player = new YT.Player('video', {
      host: 'https://www.youtube-nocookie.com',
      videoId: wanted.id,
      playerVars: {
        autoplay: wanted.plays ? 1 : 0,
        playsinline: 1,
        // Afterwards it only suggests videos from the same channel.
        rel: 0,
        start: Math.floor(wanted.start),
        hl: wanted.language,
        origin: location.origin,
      },
      events: {
        onReady: () => say({ type: 'ready' }),
        onStateChange: ({ data }) => {
          clearInterval(clock);
          if (data === PLAYING) clock = setInterval(report, EACH_MS);
          report();
        },
        onError: ({ data }) => {
          clearInterval(clock);
          say({ type: 'failed', why: NOT_ALLOWED.includes(data) ? 'notAllowed' : 'other' });
        },
      },
    });
  };

  return {
    // YouTube's script didn't load.
    isOffline: () => say({ type: 'failed', why: 'offline' }),
    pause() {
      goesOn = false;
      player?.pauseVideo?.();
    },
    // The app takes a playing video to full screen. Android hides the page for a
    // moment then, which pauses the video.
    goOn() {
      goesOn = true;
    },
    seek(seconds) {
      hasBegun = true;
      // This plays it too.
      if (isAnother()) return player.loadVideoById(wanted.id, seconds);
      player?.seekTo?.(seconds, true);
      player?.playVideo?.();
    },
  };
})();
