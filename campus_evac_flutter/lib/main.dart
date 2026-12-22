import 'client.dart';
import 'screens/home_screen.dart';
import 'ui/material.dart';
import 'ui/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeClient();
  runApp(const CampusEvacApp());
}

class CampusEvacApp extends StatelessWidget {
  const CampusEvacApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Campus Evac',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: const HomeScreen(),
  );
}
