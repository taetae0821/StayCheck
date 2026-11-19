import 'package:flutter_test/flutter_test.dart';
import 'package:staycheck/data.dart';
import 'package:staycheck/main.dart';
import 'package:staycheck/state.dart';

void main() {
  testWidgets('앱이 홈 화면으로 시작한다', (tester) async {
    await tester.pumpWidget(StayCheckApp(state: AppState()));
    await tester.pumpAndSettle();
    expect(find.text('StayCheck'), findsOneWidget);
    expect(find.text('오늘의 추천 숙소'), findsOneWidget);
  });

  test('만 나이 계산', () {
    final now = DateTime(2026, 11, 19);
    expect(ageOf('20091119', now), 17);
    expect(ageOf('20091120', now), 16);
    expect(ageOf('2009111', now), -1);
  });
}
