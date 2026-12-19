import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:univo/ui/intro/intro_screen.dart';
import 'package:univo/ui/widgets/motion.dart';

Widget _app(Widget child, {bool reduceMotion = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  testWidgets('intro plays, then hands over', (tester) async {
    var done = false;
    await tester.pumpWidget(_app(IntroScreen(onDone: () => done = true)));
    await tester.pump(const Duration(milliseconds: 800));
    expect(done, isFalse);
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(find.text('univo'), findsOneWidget);
  });

  testWidgets('intro is skipped when animations are off', (tester) async {
    var done = false;
    await tester.pumpWidget(
        _app(IntroScreen(onDone: () => done = true), reduceMotion: true));
    await tester.pump();
    expect(done, isTrue);
  });

  testWidgets('count rolls to the new number and hides zero', (tester) async {
    await tester.pumpWidget(_app(const RollingCount(2)));
    expect(find.text('2'), findsOneWidget);
    await tester.pumpWidget(_app(const RollingCount(3)));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsNothing);
    await tester.pumpWidget(_app(const RollingCount(0)));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsNothing);
  });

  testWidgets('liking runs the burst and settles', (tester) async {
    await tester.pumpWidget(_app(const LikeHeart(liked: false)));
    await tester.pumpWidget(_app(const LikeHeart(liked: true)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byType(LikeHeart), findsOneWidget);
  });

  testWidgets('double-tap calls the like action', (tester) async {
    var likes = 0;
    await tester.pumpWidget(_app(DoubleTapHeart(
      onDoubleTap: () => likes++,
      child: const SizedBox.square(dimension: 200),
    )));
    final center = tester.getCenter(find.byType(DoubleTapHeart));
    await tester.tapAt(center);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(center);
    await tester.pumpAndSettle();
    expect(likes, 1);
  });

  testWidgets('loading placeholders shimmer, and stand still when asked',
      (tester) async {
    await tester.pumpWidget(_app(const SizedBox(
        height: 600, width: 400, child: PostSkeletonList(count: 3))));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(Shimmer), findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpWidget(_app(
        const SizedBox(
            height: 600, width: 400, child: PostSkeletonList(count: 3)),
        reduceMotion: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });
}
