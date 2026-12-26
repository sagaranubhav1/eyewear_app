import 'package:intl/intl.dart';

class Formatters {
  const Formatters._();

  static final _date = DateFormat('d MMM yyyy');
  static final _dateTime = DateFormat('d MMM, h:mm a');
  static final _time = DateFormat('h:mm a');
  static final _day = DateFormat('EEE d MMM');

  static String date(DateTime value) => _date.format(value);
  static String dateTime(DateTime value) => _dateTime.format(value);
  static String time(DateTime value) => _time.format(value);
  static String day(DateTime value) => _day.format(value);

  static String rx(double sphere, double cylinder, int axis) {
    String signed(double value) {
      final body = value.abs().toStringAsFixed(2);
      if (value > 0) return '+$body';
      if (value < 0) return '-$body';
      return body;
    }

    if (cylinder == 0) return signed(sphere);
    return '${signed(sphere)} / ${signed(cylinder)} x $axis';
  }
}
