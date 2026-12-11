import 'package:material_ui/material_ui.dart';

import '../models/generator_models.dart';
import '../services/firebase_service.dart';
import '../theme/app_theme.dart';
import '../widgets/back_navigation.dart';

/// Full-screen account editor opened when tapping Edit on the "إدارة المولدة" card in الحساب.
/// Allows updating station details, owner phone, email address, and adding/changing password.
class EditOwnerAccountScreen extends StatefulWidget {
  final GeneratorController controller;

  const EditOwnerAccountScreen({
    super.key,
    required this.controller,
  });

  @override
  State<EditOwnerAccountScreen> createState() => _EditOwnerAccountScreenState();
}

class _EditOwnerAccountScreenState extends State<EditOwnerAccountScreen>
    with WidgetsBindingObserver {
  late final TextEditingController _stationNameCtrl;
  late final TextEditingController _ownerNameCtrl;
  late final TextEditingController _ownerPhoneCtrl;
  late final TextEditingController _emailCtrl;
  final TextEditingController _passwordCtrl = TextEditingController();

  final FocusNode _phoneFocusNode = FocusNode();
  bool _phoneExited = false;
  bool _obscurePassword = true;
  bool _submitAttempted = false;
  bool _isBusy = false;
  String? _authErrorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _stationNameCtrl = TextEditingController(text: widget.controller.stationName);
    _ownerNameCtrl = TextEditingController(text: widget.controller.managerName);
    _ownerPhoneCtrl = TextEditingController(text: widget.controller.ownerPhone);
    _emailCtrl = TextEditingController(text: widget.controller.ownerEmail);
    _phoneFocusNode.addListener(_onPhoneFocusChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _phoneFocusNode.removeListener(_onPhoneFocusChanged);
    _phoneFocusNode.dispose();
    _stationNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _ownerPhoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onPhoneFocusChanged() {
    if (!_phoneFocusNode.hasFocus && _ownerPhoneCtrl.text.trim().isNotEmpty) {
      setState(() => _phoneExited = true);
    } else {
      setState(() {});
    }
  }

  static bool _isValidElevenDigitPhone(String raw) {
    final normalized = GeneratorController.toEnglishDigits(raw.trim())
        .replaceAll(RegExp(r'\s+'), '');
    return RegExp(r'^\d{11}$').hasMatch(normalized);
  }

  static bool _isValidEmail(String raw) {
    final trimmed = GeneratorController.toEnglishDigits(raw.trim());
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
  }

  Future<void> _saveChanges() async {
    if (_isBusy) return;
    final station = GeneratorController.toEnglishDigits(
      _stationNameCtrl.text.trim(),
    );
    final owner = GeneratorController.toEnglishDigits(
      _ownerNameCtrl.text.trim(),
    );
    final phone = GeneratorController.toEnglishDigits(
      _ownerPhoneCtrl.text.trim(),
    ).replaceAll(RegExp(r'\s+'), '');
    final email = GeneratorController.toEnglishDigits(
      _emailCtrl.text.trim(),
    );
    final password = _passwordCtrl.text.trim();

    final phoneOk = phone.isEmpty || _isValidElevenDigitPhone(phone);
    final emailOk = email.isEmpty
        ? widget.controller.ownerEmail.trim().isEmpty
        : _isValidEmail(email);
    final passwordOk = password.isEmpty || password.length >= 6;

    if (station.isEmpty || owner.isEmpty || !phoneOk || !emailOk || !passwordOk) {
      if (phone.isNotEmpty && !phoneOk) {
        _phoneFocusNode.unfocus();
        _phoneExited = true;
      }
      setState(() {
        _submitAttempted = true;
        _authErrorMessage = (!passwordOk)
            ? 'كلمة المرور يجب أن تكون 6 أرقام على الأقل'
            : null;
      });
      return;
    }

    final emailChanged = email.isNotEmpty &&
        email.toLowerCase() !=
            widget.controller.ownerEmail.trim().toLowerCase();
    final passwordProvided = password.isNotEmpty;

    setState(() {
      _isBusy = true;
      _authErrorMessage = null;
    });

    String updatedEmail =
        email.isNotEmpty ? email : widget.controller.ownerEmail;
    String? updatedIdToken;
    String? updatedRefreshToken;

    String activeIdToken = widget.controller.ownerIdToken;
    String activeRefreshToken = widget.controller.ownerRefreshToken;

    if (emailChanged || passwordProvided) {
      var res = await FirebaseProjectService.updateAccountCredentials(
        idToken: activeIdToken,
        refreshToken: activeRefreshToken,
        currentEmail: widget.controller.ownerEmail,
        newEmail: emailChanged ? email : null,
        newPassword: passwordProvided ? password : null,
      );
      if (!mounted) return;

      if (!res.success && res.requiresRecentLogin) {
        setState(() => _isBusy = false);
        final currentPwd = await _promptCurrentPasswordDialog();
        if (!mounted || currentPwd == null || currentPwd.isEmpty) {
          return;
        }
        setState(() => _isBusy = true);
        final reauth = await FirebaseProjectService.signInWithEmailPassword(
          email: widget.controller.ownerEmail,
          password: currentPwd,
        );
        if (!mounted) return;
        if (!reauth.success) {
          setState(() {
            _isBusy = false;
            _authErrorMessage = reauth.errorMessage ??
                'كلمة المرور الحالية غير صحيحة';
          });
          return;
        }
        activeIdToken = reauth.idToken;
        activeRefreshToken = reauth.refreshToken;
        res = await FirebaseProjectService.updateAccountCredentials(
          idToken: activeIdToken,
          refreshToken: activeRefreshToken,
          currentEmail: widget.controller.ownerEmail,
          newEmail: emailChanged ? email : null,
          newPassword: passwordProvided ? password : null,
        );
        if (!mounted) return;
      }

      if (!res.success) {
        setState(() {
          _isBusy = false;
          _authErrorMessage = res.errorMessage;
        });
        return;
      }
      if (res.email.trim().isNotEmpty) {
        updatedEmail = res.email.trim();
      }
      if (res.idToken.trim().isNotEmpty) {
        updatedIdToken = res.idToken.trim();
      }
      if (res.refreshToken.trim().isNotEmpty) {
        updatedRefreshToken = res.refreshToken.trim();
      }
    }

    widget.controller.updateStationProfile(
      station: station,
      manager: owner,
      phone: phone,
      email: updatedEmail,
      idToken: updatedIdToken,
      refreshToken: updatedRefreshToken,
    );
    await widget.controller.saveLocalBackupNow();

    if (!mounted) return;
    setState(() => _isBusy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم حفظ تعديلات الحساب بنجاح'),
        duration: Duration(seconds: 2),
      ),
    );
    Navigator.of(context).pop();
  }

  Future<void> _confirmAndScheduleAccountDeletion() async {
    if (_isBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: AppColors.surfaceCard,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppColors.borderSubtle),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.dangerRed,
                      size: 24,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'حذف الحساب نهائياً',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'هل أنت متأكد من رغبتك في حذف حسابك؟ سيتم جدولة حذف الحساب وجميع بياناتك نهائياً بعد 30 يوماً من الآن، ويمكنك التراجع وإلغاء الطلب في أي وقت قبل انتهاء المدة.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13.5,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(
                            color: AppColors.borderSubtle,
                          ),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'إلغاء',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        key: const ValueKey('confirm_delete_account_btn'),
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.dangerRed,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'تأكيد الحذف',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isBusy = true);
    await widget.controller.scheduleAccountDeletion();
    if (!mounted) return;
    setState(() => _isBusy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم جدولة حذف الحساب نهائياً بعد 30 يوماً'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  Future<String?> _promptCurrentPasswordDialog() async {
    final currentPwdCtrl = TextEditingController();
    var obscure = true;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              backgroundColor: AppColors.surfaceCard,
              surfaceTintColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: AppColors.borderSubtle),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'تأكيد كلمة المرور الحالية',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'لأمان حسابك، يرجى إدخال كلمة المرور الحالية لإتمام التعديل.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _EditAccountRoundedField(
                      controller: currentPwdCtrl,
                      label: 'كلمة المرور الحالية',
                      hint: 'أدخل كلمة المرور الحالية',
                      icon: Icons.lock_outline_rounded,
                      obscureText: obscure,
                      onToggleObscure: () =>
                          setDialogState(() => obscure = !obscure),
                      onChanged: (_) => setDialogState(() {}),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(
                                color: AppColors.borderSubtle,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            child: const Text('إلغاء'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: currentPwdCtrl.text.trim().isNotEmpty
                                ? () => Navigator.of(ctx)
                                    .pop(currentPwdCtrl.text.trim())
                                : null,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: const StadiumBorder(),
                            ),
                            child: const Text('تأكيد'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    final keyboardBottom = view.viewInsets.bottom / view.devicePixelRatio;

    final stationEmptyError =
        _submitAttempted && _stationNameCtrl.text.trim().isEmpty;
    final ownerEmptyError =
        _submitAttempted && _ownerNameCtrl.text.trim().isEmpty;
    final phoneText = _ownerPhoneCtrl.text.trim();
    final phoneInvalid =
        phoneText.isNotEmpty && !_isValidElevenDigitPhone(phoneText);
    final phoneError = (_phoneExited || _submitAttempted) && phoneInvalid;

    final emailText = _emailCtrl.text.trim();
    final emailError = _submitAttempted &&
        ((emailText.isEmpty &&
                widget.controller.ownerEmail.trim().isNotEmpty) ||
            (emailText.isNotEmpty && !_isValidEmail(emailText)));
    final passwordText = _passwordCtrl.text.trim();
    final passwordError =
        _submitAttempted && passwordText.isNotEmpty && passwordText.length < 6;

    return EdgeSwipeBack(
      onBack: () => Navigator.of(context).maybePop(),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: AppColors.scaffoldBg,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(62),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.pureBlack,
              border: Border(
                bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    AppBackButton(
                      onTap: () => Navigator.of(context).maybePop(),
                      size: 38,
                      iconSize: 22,
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'تعديل الحساب',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            keyboardBottom > 0 ? keyboardBottom + 32 : 32,
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _EditAccountRoundedField(
                    controller: _stationNameCtrl,
                    label: 'اسم المولدة',
                    hint: 'اسم المولدة',
                    icon: Icons.bolt_rounded,
                    hasError: stationEmptyError,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  _EditAccountRoundedField(
                    controller: _ownerNameCtrl,
                    label: 'اسم صاحب المولدة',
                    hint: 'اسم صاحب المولدة',
                    icon: Icons.person_rounded,
                    hasError: ownerEmptyError,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  _EditAccountRoundedField(
                    controller: _ownerPhoneCtrl,
                    focusNode: _phoneFocusNode,
                    label: 'رقم هاتف صاحب المولدة',
                    helperNote: 'سوف يظهر الرقم للمشتركين بالمولدة',
                    hint: '0770xxxxxxx',
                    icon: Icons.phone_android_rounded,
                    keyboardType: TextInputType.phone,
                    hasError: phoneError,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  _EditAccountRoundedField(
                    controller: _emailCtrl,
                    label: 'البريد الإلكتروني',
                    hint: 'البريد الإلكتروني',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    hasError: emailError,
                    onChanged: (_) => setState(() => _authErrorMessage = null),
                  ),
                  const SizedBox(height: 14),
                  _EditAccountRoundedField(
                    controller: _passwordCtrl,
                    label: 'كلمة المرور',
                    hint: 'أدخل 6 أرقام على الأقل',
                    icon: Icons.lock_outline_rounded,
                    obscureText: _obscurePassword,
                    hasError: passwordError,
                    onToggleObscure: () => setState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                    onChanged: (_) => setState(() => _authErrorMessage = null),
                  ),
                  if (_authErrorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _authErrorMessage!,
                      style: const TextStyle(
                        color: AppColors.dangerRed,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      key: const ValueKey('save_account_changes_btn'),
                      onPressed: _isBusy ? null : _saveChanges,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        shape: const StadiumBorder(),
                      ),
                      child: _isBusy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'حفظ التعديلات',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) {
                if (widget.controller.isAccountScheduledForDeletion) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.dangerRed.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.dangerRed.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              color: AppColors.dangerRed,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'تم جدولة حذف الحساب بعد ${widget.controller.accountDeletionRemainingDays} يوم (${widget.controller.accountDeletionDateFormatted})',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: OutlinedButton(
                            key: const ValueKey('cancel_delete_account_btn'),
                            onPressed: _isBusy
                                ? null
                                : () async {
                                    await widget.controller
                                        .cancelAccountDeletion();
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('تم إلغاء طلب حذف الحساب'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              shape: const StadiumBorder(),
                            ),
                            child: const Text(
                              'إلغاء حذف الحساب',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    key: const ValueKey('delete_account_btn'),
                    onPressed:
                        _isBusy ? null : _confirmAndScheduleAccountDeletion,
                    icon: const Icon(
                      Icons.delete_forever_rounded,
                      color: AppColors.dangerRed,
                      size: 21,
                    ),
                    label: const Text(
                      'حذف الحساب',
                      style: TextStyle(
                        color: AppColors.dangerRed,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor:
                          AppColors.dangerRed.withValues(alpha: 0.08),
                      side: BorderSide(
                        color: AppColors.dangerRed.withValues(alpha: 0.55),
                        width: 1.2,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EditAccountRoundedField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String label;
  final String? helperNote;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final bool obscureText;
  final VoidCallback? onToggleObscure;
  final bool hasError;
  final ValueChanged<String> onChanged;

  const _EditAccountRoundedField({
    required this.controller,
    this.focusNode,
    required this.label,
    this.helperNote,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.obscureText = false,
    this.onToggleObscure,
    this.hasError = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    Widget? suffix;
    if (onToggleObscure != null) {
      suffix = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasError)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 2),
              child: Icon(
                Icons.error_outline_rounded,
                color: AppColors.dangerRed,
                size: 18,
              ),
            ),
          IconButton(
            onPressed: onToggleObscure,
            splashRadius: 18,
            icon: Icon(
              obscureText
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: AppColors.textSecondary,
              size: 19,
            ),
          ),
        ],
      );
    } else if (hasError) {
      suffix = const Icon(
        Icons.error_outline_rounded,
        color: AppColors.dangerRed,
        size: 18,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (helperNote != null && helperNote!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: AppColors.primaryBlue,
                size: 15,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  helperNote!,
                  style: const TextStyle(
                    color: AppColors.primaryBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 7),
        SizedBox(
          height: 48,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: keyboardType,
            obscureText: obscureText,
            onChanged: onChanged,
            scrollPadding: EdgeInsets.zero,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
            cursorColor: AppColors.primaryBlue,
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
              prefixIcon: Icon(
                icon,
                color: hasError ? AppColors.dangerRed : AppColors.primaryBlue,
                size: 19,
              ),
              suffixIcon: suffix,
              filled: true,
              fillColor: AppColors.scaffoldBg,
              contentPadding: const EdgeInsetsDirectional.fromSTEB(
                14,
                13,
                14,
                13,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(
                  color: hasError
                      ? AppColors.dangerRed
                      : const Color(0xFF253044),
                  width: hasError ? 1.6 : 1.15,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(
                  color: hasError
                      ? AppColors.dangerRed
                      : AppColors.primaryBlue,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
