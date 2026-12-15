import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shwe_yat/app.dart';

void main() {
  final views = <String, Widget Function()>{
    'ListView': () => ListView(
      children: const [SizedBox(height: 1800)],
    ),
    'SingleChildScrollView': () => const SingleChildScrollView(
      child: SizedBox(width: double.infinity, height: 1800),
    ),
    'CustomScrollView': () => const CustomScrollView(
      slivers: [SliverToBoxAdapter(child: SizedBox(height: 1800))],
    ),
    'GridView': () => GridView.count(
      crossAxisCount: 2,
      children: List.generate(20, (_) => const SizedBox.expand()),
    ),
    'horizontal list': () => ListView(
      scrollDirection: Axis.horizontal,
      children: const [SizedBox(width: 2400)],
    ),
    'PageView': () => PageView(
      children: const [SizedBox.expand(), SizedBox.expand()],
    ),
  };

  for (final entry in views.entries) {
    testWidgets('${entry.key} scrolls but stays clamped at both edges', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          scrollBehavior: const ShweYatScrollBehavior(),
          home: Scaffold(body: entry.value()),
        ),
      );
      await tester.pumpAndSettle();
      final scrollable = find.byType(Scrollable);
      final position = tester.state<ScrollableState>(scrollable).position;
      final delta = position.axis == Axis.vertical
          ? const Offset(0, 140)
          : const Offset(140, 0);

      Future<void> pullPastEdge(Offset drag, double edge) async {
        final gesture = await tester.startGesture(tester.getCenter(scrollable));
        await gesture.moveBy(drag);
        await tester.pump();
        await gesture.moveBy(drag);
        await tester.pump();
        expect(position.pixels, edge);
        expect(find.byType(StretchingOverscrollIndicator), findsNothing);
        expect(find.byType(GlowingOverscrollIndicator), findsNothing);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(position.pixels, edge);
      }

      await pullPastEdge(delta, position.minScrollExtent);
      await tester.drag(scrollable, -delta * 4);
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(position.minScrollExtent));
      if (entry.key == 'PageView') {
        expect(position.pixels, position.maxScrollExtent);
      }
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      await pullPastEdge(-delta, position.maxScrollExtent);
    });
  }
}
