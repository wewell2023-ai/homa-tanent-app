import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:building_management_app/features/home/widgets/building_hero_foreground_image.dart';

class _DelayedTestImageProvider
    extends ImageProvider<_DelayedTestImageProvider> {
  const _DelayedTestImageProvider({this.gate, this.error});

  final Future<void>? gate;
  final Object? error;

  @override
  Future<_DelayedTestImageProvider> obtainKey(
    ImageConfiguration configuration,
  ) {
    return SynchronousFuture<_DelayedTestImageProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _DelayedTestImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(_loadAsync(key, decode));
  }

  Future<ImageInfo> _loadAsync(
    _DelayedTestImageProvider key,
    ImageDecoderCallback decode,
  ) async {
    if (key.gate != null) {
      await key.gate;
    }
    if (key.error != null) {
      throw key.error!;
    }

    final image = await _createTestImage();
    return ImageInfo(image: image);
  }
}

Future<ui.Image> _createTestImage() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 1, 1),
    Paint()..color = const Color(0xFFFFFFFF),
  );
  return recorder.endRecording().toImage(1, 1);
}

Widget _buildHero({
  required String? imageUrl,
  ImageProvider<Object>? imageProviderOverride,
  Duration fadeDuration = const Duration(milliseconds: 280),
}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: SizedBox(
        key: const Key('hero_shell'),
        width: 292,
        height: 214,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(
              key: Key('weather_background'),
              color: Color(0xFF0B5FFF),
            ),
            const Positioned(
              left: 16,
              top: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sunset Towers'),
                  Text('1178 Heffley Crescent'),
                  Text('Sunny'),
                  Text('25°'),
                ],
              ),
            ),
            BuildingHeroForegroundImage(
              imageUrl: imageUrl,
              buildingId: 'building-1',
              assetKey: 'day',
              fadeDuration: fadeDuration,
              imageProviderOverride: imageProviderOverride,
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('image loading state has no gray overlay', (tester) async {
    final gate = Completer<void>();
    await tester.pumpWidget(
      _buildHero(
        imageUrl: 'https://example.com/theme.png',
        imageProviderOverride: _DelayedTestImageProvider(gate: gate.future),
      ),
    );

    expect(find.byKey(const Key('weather_background')), findsOneWidget);
    expect(
      find.byKey(const Key('building_hero_foreground_loading')),
      findsOneWidget,
    );
    expect(find.byType(CupertinoActivityIndicator), findsNothing);
    expect(
      find.byKey(const Key('building_hero_foreground_image')),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('hero_shell')),
        matching: find.byType(ColoredBox),
      ),
      findsOneWidget,
    );
  });

  testWidgets('successful image fades in', (tester) async {
    final gate = Completer<void>();
    await tester.pumpWidget(
      _buildHero(
        imageUrl: 'https://example.com/theme.png',
        imageProviderOverride: _DelayedTestImageProvider(gate: gate.future),
        fadeDuration: const Duration(milliseconds: 300),
      ),
    );

    expect(
      find.byKey(const Key('building_hero_foreground_loading')),
      findsOneWidget,
    );

    gate.complete();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('building_hero_foreground_image')),
      findsOneWidget,
    );
    final fade = tester.widget<TweenAnimationBuilder<double>>(
      find.byKey(const Key('building_hero_foreground_fade')),
    );
    expect(fade.duration, const Duration(milliseconds: 300));
  });

  testWidgets('failed image keeps weather background', (tester) async {
    await tester.pumpWidget(
      _buildHero(
        imageUrl: 'https://example.com/broken.png',
        imageProviderOverride: _DelayedTestImageProvider(
          error: StateError('offline'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byKey(const Key('weather_background')), findsOneWidget);
    expect(
      find.byKey(const Key('building_hero_foreground_error')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('building_hero_foreground_image')),
      findsNothing,
    );
    expect(find.text('Sunset Towers'), findsOneWidget);
  });

  testWidgets('empty image URL keeps weather background', (tester) async {
    await tester.pumpWidget(_buildHero(imageUrl: ''));

    expect(find.byKey(const Key('weather_background')), findsOneWidget);
    expect(
      find.byKey(const Key('building_hero_foreground_empty')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('building_hero_foreground_image')),
      findsNothing,
    );
  });

  testWidgets('hero dimensions remain unchanged before and after load', (
    tester,
  ) async {
    final gate = Completer<void>();
    await tester.pumpWidget(
      _buildHero(
        imageUrl: 'https://example.com/theme.png',
        imageProviderOverride: _DelayedTestImageProvider(gate: gate.future),
      ),
    );

    final beforeSize = tester.getSize(find.byKey(const Key('hero_shell')));

    gate.complete();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));

    final afterSize = tester.getSize(find.byKey(const Key('hero_shell')));
    expect(afterSize, equals(beforeSize));
  });

  testWidgets('building information remains visible during loading', (
    tester,
  ) async {
    final gate = Completer<void>();
    await tester.pumpWidget(
      _buildHero(
        imageUrl: 'https://example.com/theme.png',
        imageProviderOverride: _DelayedTestImageProvider(gate: gate.future),
      ),
    );

    expect(find.text('Sunset Towers'), findsOneWidget);
    expect(find.text('1178 Heffley Crescent'), findsOneWidget);
    expect(find.text('Sunny'), findsOneWidget);
    expect(find.text('25°'), findsOneWidget);
    expect(
      find.byKey(const Key('building_hero_foreground_image')),
      findsNothing,
    );
  });
}
