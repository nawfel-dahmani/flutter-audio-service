import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:just_audio/just_audio.dart';

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  await Future.delayed(const Duration(seconds: 1));

  final player = AudioPlayer();

  try {
    await player.setAudioSource(
      AudioSource.uri(Uri.parse('asset:///assets/sounds/music.mp3')),
    );

    // Show initial notification with audio info
    if (service is AndroidServiceInstance) {
      await service.setForegroundNotificationInfo(
        title: '🎵 Now Playing',
        content: 'music.mp3 ▶ Playing',
      );
    }

    log('Audio started');
    player.play();

    // Update notification every second with current position
    player.positionStream.listen((position) async {
      final duration = player.duration ?? Duration.zero;
      final pos = _fmt(position);
      final dur = _fmt(duration);

      if (service is AndroidServiceInstance) {
        await service.setForegroundNotificationInfo(
          title: '🎵 Now Playing — music.mp3',
          content: '▶  $pos / $dur',
        );
      }
    });

    // Stop service when audio finishes
    player.playerStateStream.listen((state) async {
      if (state.processingState == ProcessingState.completed) {
        if (service is AndroidServiceInstance) {
          await service.setForegroundNotificationInfo(
            title: '🎵 Finished',
            content: 'music.mp3 ⏹ Stopped',
          );
        }
        log('Audio completed');
        service.stopSelf();
      }
    });
  } catch (e) {
    log('Error: $e');
    service.stopSelf();
  }
}

String _fmt(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$m:$s';
}

Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      isForegroundMode: true,
      autoStart: true,
      notificationChannelId: 'audio_channel',
      initialNotificationTitle: '🎵 Audio Service',
      initialNotificationContent: 'Starting...',
      foregroundServiceNotificationId: 1,
    ),
    iosConfiguration: IosConfiguration(autoStart: true, onForeground: onStart),
  );

  service.startService();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeService();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TP3 - Media Service',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: Scaffold(
        appBar: AppBar(title: const Text('TP3 - Media Service')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.music_note, size: 80, color: Colors.deepPurple),
              SizedBox(height: 20),
              Text(
                '🎵 Audio playing in background!',
                style: TextStyle(fontSize: 18),
              ),
              SizedBox(height: 10),
              Text(
                'Check your notification bar 🔔',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
