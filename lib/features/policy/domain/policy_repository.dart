import 'package:taxila_one/features/policy/domain/academic_policy.dart';

abstract interface class PolicyRepository {
  /// The edited policy, or the built-in default if none was saved.
  Stream<AcademicPolicy> watch();

  /// Throws a `ValidationFailure` if [policy] has issues.
  Future<void> save(AcademicPolicy policy);
  Future<void> resetToDefault();
}
