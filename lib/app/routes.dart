/// Every path in the app. Screens navigate with these, never with string
/// literals.
abstract final class Routes {
  static const welcome = '/welcome';
  static const profileSetup = '/welcome/profile';

  static const home = '/home';

  static const timetable = '/timetable';
  static String slotNew({int? weekday}) =>
      weekday == null ? '/timetable/new' : '/timetable/new?weekday=$weekday';
  static String slotEdit(int id) => '/timetable/slot/$id';

  static const attendance = '/attendance';
  static String attendanceCourse(int courseId) =>
      '/attendance/course/$courseId';
  static const grades = '/grades';

  static const more = '/more';
  static const courses = '/more/courses';
  static const courseNew = '/more/courses/new';
  static String courseEdit(int id) => '/more/courses/$id';
  static const profileEdit = '/more/profile';
  static const profileSetupFromMore = '/more/own-data';
  static const about = '/more/about';
}
