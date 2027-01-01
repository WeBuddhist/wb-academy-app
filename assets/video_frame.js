// Runs in each frame of the app's page with a video, before the frame's own
// scripts. YouTube's player is in one of them.
//
// - Tells the app whether the video is wide or upright, for full screen on
//   Android.
// - Ends the small window that an iPhone offers in full screen. The video would
//   go on in it after the learner left the lesson.
//
// Tested by test/lesson/video_page_test.mjs.
(() => {
  // Videos tell this only to themselves, unless someone listens on the way there.
  const onVideo = (event, act) =>
    document.addEventListener(event, ({ target }) => act(target), true);

  onVideo('loadedmetadata', ({ videoWidth, videoHeight }) => {
    if (!videoWidth || !window.WbVideo) return;
    WbVideo.postMessage(
      JSON.stringify({ type: 'shape', isUpright: videoHeight > videoWidth }),
    );
  });

  onVideo('webkitpresentationmodechanged', (video) => {
    if (video.webkitPresentationMode === 'picture-in-picture') {
      video.webkitSetPresentationMode('inline');
    }
  });
})();
