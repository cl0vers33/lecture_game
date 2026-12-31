import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stand_duel/features/result/result_page.dart';
import 'package:stand_duel/game/agent_defs.dart';
import 'package:stand_duel/game/item_defs.dart';
import 'package:stand_duel/game/run_result.dart';

void main() {
  testWidgets('结算页在手机宽度下正常渲染', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final result = RunResult(
      agent: kAgents.first,
      win: true,
      floorReached: 3,
      roomsCleared: 9,
      kills: 24,
      coins: 81,
      seconds: 372,
      hitsTaken: 2,
      items: [itemById('split_round'), itemById('life_capsule')],
    );

    await tester.pumpWidget(MaterialApp(home: ResultPage(result: result)));
    await tester.pumpAndSettle();

    expect(find.text('任务完成'), findsAtLeastNWidgets(1));
    expect(find.text('再来一局'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
