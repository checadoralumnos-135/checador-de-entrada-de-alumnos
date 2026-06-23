import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'presentation/screens/main_menu_screen.dart';
import 'presentation/screens/scan_qr_screen.dart';
import 'presentation/screens/download_info_screen.dart';
import 'presentation/screens/search_student_screen.dart';
import 'presentation/screens/create_student.dart';
import 'presentation/screens/students_list.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://yhjafazkervajysasfxe.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InloamFmYXprZXJ2YWp5c2FzZnhlIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODIwOTAxMjAsImV4cCI6MjA5NzY2NjEyMH0.ExgWe12thZ23fO_cuqk6S7EFIoT_t-R4_nfJImlY7ug'
 );

  runApp(const ChecadorApp());
}

class ChecadorApp extends StatelessWidget {
  const ChecadorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Checador Escolar',
      theme: ThemeData(
        primaryColor: Colors.blue,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          primary: Colors.blue,
          secondary: Colors.purple,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
            textStyle: const TextStyle(fontSize: 16),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.grey.shade100,
          prefixIconColor: Colors.blue,
        ),
      ),
      initialRoute: '/mainMenu',
      routes: {
        '/mainMenu': (context) => const MainMenuScreen(),
        '/scanQr': (context) => const ScanQrScreen(),
        '/createStudent': (context) => const CreateStudentScreen(),
        '/downloadInfo': (context) => const DownloadInfoScreen(),
        '/searchStudent': (context) => const SearchStudentScreen(),
        '/studentsList': (context) => const StudentsListScreen(),
      },
    );
  }
}
