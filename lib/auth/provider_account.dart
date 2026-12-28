/// A company whose accounts people can use here.
enum AccountProvider {
  google('Google', 'google-oauth2'),
  apple('Apple', 'apple-id');

  const AccountProvider(this.title, this.serverName);

  final String title;

  /// What the server calls it.
  final String serverName;
}

/// Someone's account at an [AccountProvider], as the phone gave it to the app.
class ProviderAccount {
  const ProviderAccount({
    required this.provider,
    required this.token,
    required this.name,
    required this.email,
  });

  final AccountProvider provider;

  /// Proves to the server whose account it is, for an hour or longer.
  final String token;

  /// Empty if the provider doesn't say.
  final String name;
  final String email;
}
