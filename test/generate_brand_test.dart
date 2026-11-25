import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'gerar ícones da marca usando a mesma pata Material do aplicativo',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final loader = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await loader.load();
      Future<Uint8List> render(int size) async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawColor(const Color(0xFFE8743B), BlendMode.src);
        final painter = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: String.fromCharCode(Icons.pets_rounded.codePoint),
            style: TextStyle(
              fontFamily: Icons.pets_rounded.fontFamily,
              fontSize: size * .60,
              color: Colors.white,
            ),
          ),
        )..layout();
        painter.paint(
          canvas,
          Offset((size - painter.width) / 2, (size - painter.height) / 2),
        );
        final picture = recorder.endRecording();
        final image = await picture.toImage(size, size);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        picture.dispose();
        painter.dispose();
        return data!.buffer.asUint8List();
      }

      Future<void> save(String path, int size) async {
        final file = File(path);
        await file.parent.create(recursive: true);
        await file.writeAsBytes(await render(size));
      }

      await save('assets/brand/buscapet-icon-1024.png', 1024);
      for (final entry in {
        'mdpi': 48,
        'hdpi': 72,
        'xhdpi': 96,
        'xxhdpi': 144,
        'xxxhdpi': 192,
      }.entries) {
        await save(
          'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
          entry.value,
        );
      }
      for (final size in [192, 512]) {
        await save('web/icons/Icon-$size.png', size);
        await save('web/icons/Icon-maskable-$size.png', size);
      }
      await save('web/favicon.png', 48);
      for (final file in Directory(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset',
      ).listSync().whereType<File>()) {
        final match = RegExp(r'Icon-App-([0-9.]+)x[0-9.]+@([123])x.png')
            .firstMatch(file.uri.pathSegments.last);
        if (match != null) {
          await save(
            file.path,
            (double.parse(match[1]!) * int.parse(match[2]!)).round(),
          );
        }
      }
      final mac = Directory('macos/Runner/Assets.xcassets/AppIcon.appiconset');
      if (mac.existsSync()) {
        for (final file in mac.listSync().whereType<File>()) {
          final match = RegExp(r'app_icon_(\d+).png')
              .firstMatch(file.uri.pathSegments.last);
          if (match != null) await save(file.path, int.parse(match[1]!));
        }
      }
      final png = await render(256);
      final header = ByteData(22)
        ..setUint16(2, 1, Endian.little)
        ..setUint16(4, 1, Endian.little)
        ..setUint16(10, 1, Endian.little)
        ..setUint16(12, 32, Endian.little)
        ..setUint32(14, png.length, Endian.little)
        ..setUint32(18, 22, Endian.little);
      await File('windows/runner/resources/app_icon.ico')
          .writeAsBytes([...header.buffer.asUint8List(), ...png]);
      expect(
        File('assets/brand/buscapet-icon-1024.png').lengthSync(),
        greaterThan(1000),
      );
    },
  );
}
