/// What the server answers to a lesson's request, and whether that stores the
/// lesson as complete.
({String answer, bool completes}) answerTo(String handler) => switch (handler) {
  'publish_completion' => (answer: '{"result": "ok"}', completes: true),
  'xmodule_handler/problem_check' => (
    answer: '{"success": "correct"}',
    completes: true,
  ),
  _ => (answer: '{}', completes: false),
};

/// A small page that talks to the server the way Open edX's lesson pages do:
/// it reads `csrftoken` once, and sends it with each request.
String lessonPage(
  String id, {
  required String courseId,
  required bool isComplete,
}) =>
    '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>body { font: 16px sans-serif; background: #fff; color: #222; }</style>
<script>
  const csrf = (document.cookie.match(/csrftoken=([^;]*)/) || [])[1];
  function post(block, handler, done) {
    const request = new XMLHttpRequest();
    request.open('POST', '/courses/$courseId/xblock/' + block + '/handler/' + handler);
    request.setRequestHeader('X-CSRFToken', csrf);
    request.onload = () => {
      new Image().src = '/heard?' + handler + ' ' + request.status;
      if (done) done(request);
    };
    request.send('{}');
  }
  // Sooner than a real page would, to catch a script that arrives too late.
  ${id.contains('html') && !isComplete ? "post('$id', 'publish_completion');" : ''}
</script>
</head>
<body>
<section id="course-content"><main>${_content(id, isComplete: isComplete)}</main></section>
</body>
</html>''';

String _content(String id, {required bool isComplete}) {
  if (id.contains('multilingual_text')) {
    final child = id
        .replaceFirst('multilingual_text', 'html')
        .replaceFirst('prayer', 'tibetan');
    return '''
<h2>སྨོན་ལམ།</h2>
<p>བདེ་གཤེགས་སྙིང་པོས་འགྲོ་ཀུན་ཡོངས་ལ་ཁྱབ། །སེམས་ནི་རྒྱ་ཆེན་མཆོག་ཏུ་རབ་བསྐྱེད་ནས། །</p>
<p>བསྒྲུབས་ རྒྱུད་ ཧཱུྃ་ ཀྵ་ སྐྱབས་</p>
<p>May all beings be well.</p>
<script>
  if (!$isComplete) setTimeout(() => {
    post('$id', 'publish_completion');
    post('$child', 'publish_completion');
  }, 500);
</script>''';
  }
  if (id.contains('problem')) {
    return '''
<h2>What is 6 × 7?</h2>
<input id="answer" value="42">
<button id="submit">Submit</button> <span id="result"></span>
<script>
  const submit = document.getElementById('submit');
  submit.onclick = () => post('$id', 'xmodule_handler/problem_check',
    (request) => { document.getElementById('result').textContent = request.status; });
  // For tests, which can't tap inside a web view.
  const check = setInterval(async () => {
    if (await (await fetch('/learner-submits')).text() !== 'true') return;
    clearInterval(check);
    submit.click();
  }, 200);
</script>''';
  }
  if (id.contains('openassessment')) {
    return '''
<h2>Essay</h2>
<p>Attach a file: <input type="file" accept=".pdf, .png, .jpg"></p>
<p><button onclick="confirm('Submit your essay?')">Submit</button></p>
<p><a href="https://example.org/">A link that leaves the site</a></p>
<script>
  document.querySelector('input').onchange = async (event) => {
    const file = event.target.files[0];
    // Reading it proves that it could be uploaded.
    const text = await file.text();
    new Image().src = '/heard?file ' + file.name + ' ' + file.type + ' ' + text.length;
  };
</script>''';
  }
  return '''
<h2>Introduction</h2>
<p>Welcome to the course.</p>
<img alt="" width="120" height="80" src="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg'%3E%3Crect width='120' height='80' fill='%23fc8044'/%3E%3C/svg%3E">''';
}
