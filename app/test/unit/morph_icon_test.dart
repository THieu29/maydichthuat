import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vtrans_app/domain/morph_engine.dart';
import 'package:vtrans_app/ui/core/widgets/morph_icon.dart';

void main() {
  group('MorphEngine core algorithms', () {
    test('parses every icon in MorphIcons.all and resamples to N uniform points', () {
      expect(MorphIcons.all.length, greaterThanOrEqualTo(37));
      final ids = <String>{};
      for (final icon in MorphIcons.all) {
        expect(ids.add(icon.id), isTrue, reason: 'Duplicate id: ${icon.id}');
        final cubics = MorphEngine.cubicsOf(icon);
        expect(cubics, isNotEmpty, reason: icon.id);
        final sampled = MorphEngine.sampledOf(icon);
        expect(sampled, hasLength(cubics.length));
        for (final sub in sampled) {
          expect(sub.pts, hasLength(MorphEngine.defaultSamples * 2));
          expect(sub.pts.every((v) => v.isFinite), isTrue);
        }
      }
    });

    test('all interactive UI transition pairs build valid finite morph plans', () {
      const pairs = [
        (MorphIcons.clock, MorphIcons.checkCircle),
        (MorphIcons.circle, MorphIcons.checkCircle),
        (MorphIcons.sparkles, MorphIcons.cloud),
        (MorphIcons.info, MorphIcons.checkCircle),
        (MorphIcons.mic, MorphIcons.xCircle),
        (MorphIcons.play, MorphIcons.stop),
        (MorphIcons.chevronDown, MorphIcons.chevronUp),
        (MorphIcons.copy, MorphIcons.check),
        (MorphIcons.summarize, MorphIcons.refresh),
        (MorphIcons.selectAll, MorphIcons.deselect),
        (MorphIcons.sensorsOn, MorphIcons.sensorsOff),
      ];
      for (final (from, to) in pairs) {
        final plan = MorphEngine.planBetween(from, to);
        expect(plan.items, isNotEmpty, reason: '${from.id} -> ${to.id}');
        for (final t in [0.0, 0.25, 0.5, 0.75, 1.0]) {
          final frame = MorphEngine.interpolate(plan, t);
          expect(frame, hasLength(plan.items.length));
          for (final sub in frame) {
            expect(sub.pts.every((v) => v.isFinite), isTrue);
          }
        }
      }
    });

    test('Procrustes alignment yields near-zero residual on congruent shapes', () {
      const square = MorphIconData('sq-a', [
        MorphRect(x: 4, y: 4, width: 8, height: 8),
      ]);
      const shiftedScaled = MorphIconData('sq-b', [
        MorphRect(x: 6, y: 8, width: 16, height: 16),
      ]);
      final sa = MorphEngine.sampledOf(square).single.pts;
      final sb = MorphEngine.sampledOf(shiftedScaled).single.pts;
      final sim = MorphEngine.procrustes(sa, sb, (8, 8), (14, 16));
      expect(sim.sigma, closeTo(2.0, 0.05));
      expect(sim.theta.abs(), lessThan(0.05));
      expect(sim.res, lessThan(0.05));
    });

    test('planBetween handles single and multi-subpath transitions smoothly', () {
      final plan = MorphEngine.planBetween(
        MorphIcons.play,
        MorphIcons.sensorsOn,
      );
      expect(plan.items, hasLength(MorphEngine.cubicsOf(MorphIcons.sensorsOn).length));

      final f0 = MorphEngine.interpolate(plan, 0.0);
      final fMid = MorphEngine.interpolate(plan, 0.5);
      final f1 = MorphEngine.interpolate(plan, 1.0);
      expect(f0, hasLength(plan.items.length));
      expect(fMid, hasLength(plan.items.length));
      expect(f1, hasLength(plan.items.length));
      for (var i = 0; i < plan.items.length; i++) {
        expect(f0[i].pts.every((v) => v.isFinite), isTrue);
        expect(fMid[i].pts.every((v) => v.isFinite), isTrue);
        expect(f1[i].pts.every((v) => v.isFinite), isTrue);
      }

      // Check endpoint accuracy at t = 1 against target bO
      for (var k = 0; k < plan.items.length; k++) {
        final item = plan.items[k];
        final frameEnd = f1[k].pts;
        for (var i = 0; i < frameEnd.length; i++) {
          expect(frameEnd[i], closeTo(item.bO[i], 1e-4));
        }
      }
    });
  });

  group('MorphIcon widget', () {
    testWidgets('morphs between icons using spring physics and settles cleanly', (
      tester,
    ) async {
      var active = MorphIcons.play;
      late StateSetter setHostState;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: StatefulBuilder(
                builder: (context, setState) {
                  setHostState = setState;
                  return MorphIcon(
                    key: const Key('test-morph'),
                    icon: active,
                    size: 24,
                    semanticLabel: 'Play toggle',
                  );
                },
              ),
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Play toggle'), findsOneWidget);
      setHostState(() => active = MorphIcons.stop);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('respects disableAnimations (prefers-reduced-motion)', (
      tester,
    ) async {
      var active = MorphIcons.copy;
      late StateSetter setHostState;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  setHostState = setState;
                  return MorphIcon(icon: active, size: 20);
                },
              ),
            ),
          ),
        ),
      );

      setHostState(() => active = MorphIcons.check);
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
