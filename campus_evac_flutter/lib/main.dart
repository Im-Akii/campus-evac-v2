import 'package:google_fonts/google_fonts.dart';

import 'client.dart';
import 'screens/home_screen.dart';
import 'ui/material.dart';
import 'ui/phone_size.dart';
import 'ui/theme.dart';
import 'ui/touch.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeClient();
  // Waits a moment for the lettering, so that it does not change on screen.
  // Without a connection to the font server the app starts without it.
  await GoogleFonts.pendingFonts([
    plain(16),
    strong(16),
    strong(16).copyWith(fontWeight: FontWeight.w900).sign,
  ]).timeout(const Duration(seconds: 2)).then((_) {}, onError: (_) {});
  runApp(const CampusEvacApp());
}

class CampusEvacApp extends StatelessWidget {
  const CampusEvacApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Campus Evac',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    builder: (context, screen) => Listener(
      onPointerDown: noticeTouch,
      child: PhoneSize(child: screen!),
    ),
    home: const HomeScreen(),
  );
}
