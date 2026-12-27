import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:taxila_one/app/app_config.dart';
import 'package:taxila_one/app/routes.dart';
import 'package:taxila_one/core/clock.dart';
import 'package:taxila_one/core/theme/app_theme.dart';
import 'package:taxila_one/core/theme/tokens.dart';
import 'package:taxila_one/core/widgets/dialogs.dart';
import 'package:taxila_one/features/onboarding/presentation/onboarding_controller.dart';
import 'package:taxila_one/features/profile/data/drift_profile_repository.dart';
import 'package:taxila_one/features/profile/domain/profile.dart';
import 'package:taxila_one/features/profile/presentation/profile_providers.dart';
import 'package:taxila_one/l10n/l10n.dart';

enum ProfileFormMode {
  /// First run of personal mode: saves to the personal database and
  /// switches to it.
  setup,

  /// Edits the profile of the current mode.
  edit,
}

class ProfileFormScreen extends ConsumerWidget {
  const ProfileFormScreen({required this.mode, super.key});

  final ProfileFormMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (mode == ProfileFormMode.setup) {
      return const _ProfileForm(mode: ProfileFormMode.setup);
    }
    final profile = ref.watch(profileProvider);
    if (!profile.hasValue) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return _ProfileForm(mode: mode, existing: profile.value);
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.mode, this.existing});

  final ProfileFormMode mode;
  final Profile? existing;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  static const maxSemester = 10;
  static const firstSession = 2000;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _department;
  late final TextEditingController _session;
  late int _semester;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _name = TextEditingController(text: p?.name);
    _department = TextEditingController(text: p?.department);
    _session = TextEditingController(text: p?.session);
    _semester = p?.semester ?? 1;
  }

  @override
  void dispose() {
    _name.dispose();
    _department.dispose();
    _session.dispose();
    super.dispose();
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? context.l10n.validationRequired : null;

  String? _validateSession(String? v) {
    final l10n = context.l10n;
    final year = int.tryParse(v?.trim() ?? '');
    final thisYear = ref.read(clockProvider)().year;
    if (year == null || year < firstSession || year > thisYear) {
      return l10n.profileSessionInvalid(firstSession, thisYear);
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final profile = Profile(
      name: _name.text.trim(),
      department: _department.text.trim(),
      session: _session.text.trim(),
      semester: _semester,
    );
    setState(() => _saving = true);
    try {
      if (widget.mode == ProfileFormMode.setup) {
        await ref
            .read(onboardingControllerProvider.notifier)
            .startPersonal(profile);
        if (mounted) context.go(Routes.home);
      } else {
        await ref.read(profileRepositoryProvider).save(profile);
        if (mounted) {
          showMessageSnackBar(context, context.l10n.profileSaved);
          context.pop();
        }
      }
    } on Exception catch (e, stack) {
      if (mounted) showFailureSnackBar(context, e, stack);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final setup = widget.mode == ProfileFormMode.setup;
    return Scaffold(
      appBar: AppBar(
        title: Text(setup ? l10n.profileSetupTitle : l10n.profileEditTitle),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(Spacing.page),
                children: [
                  if (setup) ...[
                    Text(
                      l10n.profileSetupIntro,
                      style: context.text.bodyLarge?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: Spacing.xl),
                  ],
                  TextFormField(
                    controller: _name,
                    decoration: InputDecoration(labelText: l10n.profileName),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    inputFormatters: [LengthLimitingTextInputFormatter(80)],
                    validator: _required,
                  ),
                  const SizedBox(height: Spacing.lg),
                  _DepartmentField(
                    controller: _department,
                    validator: _required,
                  ),
                  const SizedBox(height: Spacing.lg),
                  TextFormField(
                    controller: _session,
                    decoration: InputDecoration(
                      labelText: l10n.profileSession,
                      hintText: l10n.profileSessionHint,
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    validator: _validateSession,
                  ),
                  const SizedBox(height: Spacing.lg),
                  DropdownButtonFormField<int>(
                    initialValue: _semester,
                    decoration: InputDecoration(
                      labelText: l10n.profileSemester,
                    ),
                    items: [
                      for (var s = 1; s <= maxSemester; s++)
                        DropdownMenuItem(value: s, child: Text('$s')),
                    ],
                    onChanged: (v) =>
                        setState(() => _semester = v ?? _semester),
                  ),
                  const SizedBox(height: Spacing.xl),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(setup ? l10n.actionContinue : l10n.actionSave),
                  ),
                  if (setup) ...[
                    const SizedBox(height: Spacing.md),
                    Text(l10n.profilePrivacy, style: context.text.bodySmall),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Free text with suggestions from [AppConfig.departmentSuggestions].
class _DepartmentField extends StatefulWidget {
  const _DepartmentField({required this.controller, required this.validator});

  final TextEditingController controller;
  final FormFieldValidator<String> validator;

  @override
  State<_DepartmentField> createState() => _DepartmentFieldState();
}

class _DepartmentFieldState extends State<_DepartmentField> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawAutocomplete<String>(
    textEditingController: widget.controller,
    focusNode: _focusNode,
    optionsBuilder: (value) {
      final query = value.text.trim().toLowerCase();
      if (query.isEmpty) return const Iterable<String>.empty();
      return AppConfig.departmentSuggestions.where(
        (d) => d.toLowerCase().contains(query),
      );
    },
    fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: context.l10n.profileDepartment,
          ),
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          inputFormatters: [LengthLimitingTextInputFormatter(80)],
          validator: widget.validator,
          onFieldSubmitted: (_) => onSubmitted(),
        ),
    optionsViewBuilder: (context, onSelected, options) => Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 2,
        borderRadius: Radii.mdAll,
        color: context.colors.surfaceContainerHigh,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240, maxWidth: 440),
          child: ListView(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            children: [
              for (final option in options)
                ListTile(title: Text(option), onTap: () => onSelected(option)),
            ],
          ),
        ),
      ),
    ),
  );
}
