import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/foundation.dart';

import 'game_connection.dart';
import 'read_view.dart';

/// The messages between two players who are not on a call or in one room. The
/// game never listens: what they do not say out loud has to go through here.
class Talk extends ChangeNotifier {
  Talk(this._connection) {
    _connection.addListener(_follow);
  }

  final GameConnection _connection;

  /// The last message that this player has seen, or null before the first view.
  int? _readUpTo;
  int _latest = 0;
  bool _isOpen = false;

  GameView? get view => _connection.view;
  List<ChatMessage> get messages => view?.messages ?? const [];
  bool get isOpen => _isOpen;

  Iterable<ChatMessage> get _new => messages.where(
    (message) => !message.mine && message.id > (_readUpTo ?? 0),
  );

  int get unread => _new.length;

  /// What the partner said last, until it has been read.
  ChatMessage? get news => _new.lastOrNull;

  void toggle() => _show(!_isOpen);
  void close() => _show(false);

  void say(String words) {
    final text = tidyMessage(words);
    if (text.isNotEmpty) _connection.act(InputType.say, text);
  }

  void _show(bool open) {
    if (open == _isOpen) return;
    _isOpen = open;
    _readUpTo = _latest;
    notifyListeners();
  }

  void _follow() {
    if (view == null) return;
    final latest = messages.lastOrNull?.id ?? _latest;
    // After reloading the page, the old messages are not news.
    final first = _readUpTo == null;
    if (first || _isOpen) _readUpTo = latest;
    if (latest == _latest && !first) return;
    _latest = latest;
    notifyListeners();
  }

  @override
  void dispose() {
    _connection.removeListener(_follow);
    super.dispose();
  }
}

/// What this player is likely to want to say now, ready to send with one press.
/// It is only ever made of what is on their own screen.
List<String> thingsToSay(GameView view) => switch (view.phase) {
  GamePhase.lobby => const [
    'Hi! Can you read this?',
    'Yes, I can',
    'I am ready',
    'Shall we swap roles?',
  ],
  _ => [
    if (view.evacuee case final panel?) ..._fromInside(view, panel),
    if (view.warden case final panel?) ..._fromTheDesk(view, panel),
    'Yes',
    'No',
    'Wait a moment',
  ],
};

List<String> _fromInside(GameView view, EvacueePanel panel) => [
  if (panel.chosen case final chosen?)
    'I chose $chosen. Please confirm it'
  else ...[
    if (panel.cardId case final card?) 'My card says $card',
    for (final email in panel.emails ?? const <EmailClue>[])
      '${email.id} leads to ${email.link}',
    for (final computer in panel.computers ?? const <ComputerClue>[])
      '${computer.id}: ${computer.activity}',
    for (final row in panel.people ?? const <PersonPlace>[])
      '${row.person} is in the ${row.place}',
    for (final drive in panel.drives ?? const <DriveClue>[])
      '${drive.id}: ${drive.made}, '
          '${drive.isComplete ? 'complete' : 'failed'}',
    for (final row in panel.duties ?? const <DutyRow>[])
      '${row.person}, ${row.job.toLowerCase()}: ${row.needs.join(', ')}',
    for (final call in panel.calls ?? const <CallClue>[])
      '${call.id}: ${call.person}, number ${call.phone}',
    for (final network in panel.networks ?? const <NetworkClue>[])
      '${network.id} has the code ${network.code}',
    ..._clearing(panel.cleared),
  ],
  if (view.level.hasBlackout) 'I need light here',
  if (view.changesFloor) 'Which stairs are safe?',
  if (view.step == MissionStep.investigate) 'What should I look for?',
];

List<String> _fromTheDesk(GameView view, WardenPanel panel) => [
  if (view.step == MissionStep.authorize && panel.targets.length > 1)
    'Which one did you choose?',
  if (view.marks.isNotEmpty) 'Go to ${view.marks.join(' and ')}',
  for (final card in panel.cards ?? const <AccessCard>[])
    '${card.id} is for ${card.issuedTo}',
  for (final site in panel.realSites ?? const <String>[])
    '$site is a real website',
  for (final row in panel.traffic ?? const <TrafficRow>[])
    '${row.id} sends ${row.megabytes} MB/s to ${row.sendsTo}',
  for (final row in panel.signIns ?? const <SignIn>[])
    '${row.person} is signed in from the ${row.place}',
  if (panel.attackBegan case final time?) 'The ransomware started at $time',
  for (final row in panel.accounts ?? const <AccountRow>[])
    '${row.person} has the rights ${row.allowed.join(', ')}',
  for (final row in panel.contacts ?? const <StaffContact>[])
    '${row.person}: number ${row.phone}, '
        '${row.isOnDuty ? 'on duty' : 'off duty'}',
  if (view.changesFloor)
    if (view.safeStairs case final stairs?) 'Take the ${stairs.label}',
  for (final point in panel.accessPoints ?? const <AccessPoint>[])
    '${point.code} belongs in the ${point.place}',
  ..._clearing(panel.cleared),
  if (view.step == MissionStep.investigate) 'What do you see?',
];

Iterable<String> _clearing(List<String>? cleared) => [
  for (final person in cleared ?? const <String>[]) 'My logs clear $person',
];
