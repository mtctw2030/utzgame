// 五子棋基本元件測試：確認畫面能顯示標題與模式按鈕
import 'package:flutter_test/flutter_test.dart';
import 'package:utz_gomoku/main.dart';

void main() {
  testWidgets('顯示五子棋標題與模式選擇', (WidgetTester tester) async {
    await tester.pumpWidget(const GomokuApp());
    expect(find.text('五子棋'), findsOneWidget);
    expect(find.text('人機對戰'), findsOneWidget);
    expect(find.text('雙人對戰'), findsOneWidget);
  });
}
