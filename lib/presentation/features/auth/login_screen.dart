import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/feedback/app_toast.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/people.dart';
import '../../providers/app_providers.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/motion_art.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  String? _staffId;
  String _pin = '';
  String? _error;

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(shopProvider);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    _staffId ??= shop.staff.first.id;

    final panel = _LoginPanel(
      staffId: _staffId!,
      pin: _pin,
      error: _error,
      staff: shop.staff,
      shopName: shop.settings.name,
      onStaff: (id) => setState(() {
        _staffId = id;
        _error = null;
      }),
      onDigit: (digit) {
        if (_pin.length >= 4) return;
        setState(() {
          _pin += digit;
          _error = null;
        });
        if (_pin.length == 4) _submit();
      },
      onBackspace: () => setState(() {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      }),
    );

    if (!wide) {
      return Scaffold(
        backgroundColor: AppColors.teal,
        body: SafeArea(child: panel),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.ink, AppColors.teal, AppColors.inkSoft],
                ),
              ),
              padding: const EdgeInsets.all(48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LUMEN',
                    style: AppTypography.instance.brandMark,
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.sand,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: const MotionArt(asset: MotionArt.glasses, size: 140),
                  ),
                  const Spacer(),
                  Text(
                    'The optical shop,\nin one calm system.',
                    style: AppTypography.instance.displayHero,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Prescriptions, dispensing, lab jobs, repairs, stock and collections — built for the counter, the clinic and the workshop.',
                    style: AppTypography.instance.body.copyWith(color: Colors.white, height: 1.5),
                  ),
                  const Spacer(),
                  Text(
                    'Demo PINs  ·  Owner 1111  ·  Manager 2222  ·  Optometrist 3333  ·  Dispenser 4444  ·  Technician 5555',
                    style: AppTypography.instance.caption.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: panel),
        ],
      ),
    );
  }

  void _submit() {
    final result = ref.read(shopRepositoryProvider).authenticate(_staffId!, _pin);
    result.fold(
      (failure) {
        AppToast.error(failure.message, title: 'Sign-in failed');
        setState(() {
          _error = failure.message;
          _pin = '';
        });
      },
      (staff) {
        AppToast.success('Welcome back, ${staff.name.split(' ').first}.', title: 'Signed in');
        ref.read(sessionProvider.notifier).signIn(staff);
      },
    );
  }
}

class _LoginPanel extends StatelessWidget {
  const _LoginPanel({
    required this.staffId,
    required this.pin,
    required this.error,
    required this.staff,
    required this.shopName,
    required this.onStaff,
    required this.onDigit,
    required this.onBackspace,
  });

  final String staffId;
  final String pin;
  final String? error;
  final List<StaffMember> staff;
  final String shopName;
  final ValueChanged<String> onStaff;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.canvas,
      padding: const EdgeInsets.all(28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const MotionArt(asset: MotionArt.glasses, size: 96),
              const SizedBox(height: 8),
              Text(shopName, style: AppTypography.instance.displayLg),
              const SizedBox(height: 8),
              Text('Sign in with your staff PIN', style: AppTypography.instance.bodyMuted),
              const SizedBox(height: 24),
              AppPickerField<String>(
                label: 'Staff',
                value: staffId,
                searchHint: 'Search staff',
                options: [
                  for (final member in staff)
                    SheetOption(
                      value: member.id,
                      label: member.name,
                      subtitle: member.role.label,
                      icon: Icons.badge_outlined,
                    ),
                ],
                onSelected: onStaff,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  final filled = index < pin.length;
                  return Container(
                    width: 14,
                    height: 14,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? AppColors.ink : AppColors.line,
                    ),
                  );
                }),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(error!, style: AppTypography.instance.body.copyWith(color: AppColors.danger)),
              ],
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  for (final digit in ['1', '2', '3', '4', '5', '6', '7', '8', '9'])
                    _Key(label: digit, onTap: () => onDigit(digit)),
                  const SizedBox(width: 72, height: 72),
                  _Key(label: '0', onTap: () => onDigit('0')),
                  _Key(icon: Icons.backspace_outlined, onTap: onBackspace),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({this.label, this.icon, required this.onTap});

  final String? label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Center(
            child: icon != null
                ? Icon(icon)
                : Text(label!, style: AppTypography.instance.pinKey),
          ),
        ),
      ),
    );
  }
}
