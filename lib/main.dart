import 'package:flutter/material.dart';
import 'screens/camera_screen.dart';

void main() {
  runApp(const PhotoscopApp());
}

class PhotoscopApp extends StatelessWidget {
  const PhotoscopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Photoscop',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const CameraScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
