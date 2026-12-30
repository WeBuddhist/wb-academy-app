/// The date that [json] is, in the phone's own time. Null if it isn't one.
DateTime? dateFrom(Object? json) =>
    json is String ? DateTime.tryParse(json)?.toLocal() : null;

/// The text that [json] is. Null if it isn't one, or says nothing.
String? textFrom(Object? json) =>
    json is String && json.trim().isNotEmpty ? json.trim() : null;
