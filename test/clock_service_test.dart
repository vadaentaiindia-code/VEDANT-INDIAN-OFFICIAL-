import 'package:flutter_test/flutter_test.dart';
import 'package:jarvis_app/services/clock_service.dart';

void main() {
  test('timer command describes hours, minutes, and seconds', () {
    final command = ClockService.timerFor(3661);

    expect(command.reply, contains('1 ghanta'));
    expect(command.reply, contains('1 minute'));
    expect(command.reply, contains('1 second'));
  });
}
