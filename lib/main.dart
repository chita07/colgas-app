import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializar Supabase
  await Supabase.initialize(
    url: 'https://agdzrdeqswfuwrjafqbk.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFnZHpyZGVxc3dmdXdyamFmcWJrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzU2OTk1NTIsImV4cCI6MjA5MTI3NTU1Mn0.lF5IbR1JREr0-9t2l35C53H--7ibpOa-QMZIuv23T9A',
  );

  runApp(
    const ProviderScope(
      child: ColgasApp(),
    ),
  );
}
