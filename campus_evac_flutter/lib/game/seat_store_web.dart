import 'package:web/web.dart' as web;

const _key = 'campus-evac-seat';

String? readSeat() => web.window.sessionStorage.getItem(_key);

void writeSeat(String? value) => value == null
    ? web.window.sessionStorage.removeItem(_key)
    : web.window.sessionStorage.setItem(_key, value);
