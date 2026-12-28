final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Whether [text] could be an email address. Only the server knows if it is
/// one, but this finds most mistakes without asking it.
bool looksLikeEmail(String text) => _email.hasMatch(text);
