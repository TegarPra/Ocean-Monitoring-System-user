import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:web_user/providers/auth_provider.dart';
import 'package:web_user/screens/home_page.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => AuthProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ocean Monitoring System',
      theme: ThemeData(
        primaryColor: const Color(0xFF0B6EA5),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0B6EA5),
          primary: const Color(0xFF0B6EA5),
          secondary: const Color(0xFF10B981),
        ),
        fontFamily: 'Inter',
        useMaterial3: true,
      ),
      home: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          return HomePage(userId: authProvider.userId);
        },
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}