/// The address that takes a partner straight to the room with this [code].
String inviteLink(Uri page, String code) => Uri(
  scheme: page.scheme,
  host: page.host,
  port: page.hasPort ? page.port : null,
  path: page.path,
  queryParameters: {'room': code},
).toString();

final RegExp _code = RegExp(r'^[A-Z]{4}$');

/// The room that the address of this [page] invites to, if any.
String? invitedTo(Uri page) {
  final code = page.queryParameters['room']?.trim().toUpperCase();
  return code != null && _code.hasMatch(code) ? code : null;
}
