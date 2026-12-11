import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../models/generator_models.dart';
import '../services/firebase_service.dart';
import '../services/system_platform_service.dart';
import '../theme/app_theme.dart';
import '../widgets/back_navigation.dart';
import '../widgets/top_black_bar.dart';

/// Entry authentication screen shown on first-time app install.
/// Standard login layout:
/// 1. البريد الإلكتروني (without phone number or example text)
/// 2. كلمة المرور
/// 3. زر تسجيل الدخول (solid blue without glow)
/// 4. زر هل نسيت كلمة السر؟
/// 5. زر الدخول بحساب جوجل (opens phone's native Google accounts picker)
/// 6. زر إنشاء حساب
class NewUserWelcomeScreen extends StatefulWidget {
  final ValueChanged<OwnerAccountData> onAuthenticated;

  const NewUserWelcomeScreen({
    super.key,
    required this.onAuthenticated,
  });

  @override
  State<NewUserWelcomeScreen> createState() => _NewUserWelcomeScreenState();
}

class _NewUserWelcomeScreenState extends State<NewUserWelcomeScreen>
    with WidgetsBindingObserver {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();

  bool _obscurePassword = true;
  bool _submitAttempted = false;
  bool _isBusy = false;
  String? _authErrorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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

  static bool _isValidEmail(String raw) {
    final trimmed = GeneratorController.toEnglishDigits(raw.trim());
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed);
  }

  Future<void> _completeAuthenticatedSession({
    required FirebaseAuthSession session,
  }) async {
    final cleanEmail =
        GeneratorController.toEnglishDigits(session.email.trim());
    final existing = await SystemPlatformService.loadOwnerAccount();

    // Single Firestore read on fresh sign-in to restore cloud financial snapshot
    final (cloudDoc, refreshedToken) =
        await FirebaseProjectService.fetchStationDocument(
      uid: session.uid,
      idToken: session.idToken,
      refreshToken: session.refreshToken,
    );
    final activeToken = (refreshedToken != null && refreshedToken.isNotEmpty)
        ? refreshedToken
        : session.idToken;

    final localPart = cleanEmail.split('@').first.trim();
    final station = (cloudDoc != null && cloudDoc.stationName.trim().isNotEmpty)
        ? cloudDoc.stationName.trim()
        : (existing.stationName.trim().isNotEmpty
            ? existing.stationName
            : 'إدارة المولدة');
    final manager = (cloudDoc != null && cloudDoc.managerName.trim().isNotEmpty)
        ? cloudDoc.managerName.trim()
        : (existing.managerName.trim().isNotEmpty
            ? existing.managerName
            : (localPart.isNotEmpty ? localPart : 'صاحب المولدة'));
    final phone = (cloudDoc != null && cloudDoc.ownerPhone.trim().isNotEmpty)
        ? cloudDoc.ownerPhone.trim()
        : existing.ownerPhone;

    await SystemPlatformService.saveOwnerAccount(
      stationName: station,
      managerName: manager,
      ownerPhone: phone,
      email: cleanEmail,
      uid: session.uid,
      idToken: activeToken,
      refreshToken: session.refreshToken,
    );

    final accountData = OwnerAccountData(
      isRegistered: true,
      stationName: station,
      managerName: manager,
      ownerPhone: phone,
      email: cleanEmail,
      uid: session.uid,
      idToken: activeToken,
      refreshToken: session.refreshToken,
    );

    // Seed local compressed phone backup ONLY if cloud has data (and never overwrite a surviving phone backup with empty data!)
    final seedController = GeneratorController()
      ..applyInitialOwnerAccount(accountData);
    final existingLocalBackup = await SystemPlatformService.loadLocalBackup(
      fileName: seedController.localBackupFileName,
    );
    if (cloudDoc != null && cloudDoc.stateJson.trim().isNotEmpty) {
      var shouldApplyCloud = true;
      if (existingLocalBackup != null && existingLocalBackup.trim().isNotEmpty) {
        final localCheck = GeneratorController()
          ..applyInitialOwnerAccount(accountData);
        if (localCheck.importCloudStateJson(existingLocalBackup) &&
            localCheck.lastUpdatedAtMs > cloudDoc.updatedAtMs &&
            localCheck.subscribers.length >= seedController.subscribers.length) {
          shouldApplyCloud = false;
        }
      }
      if (shouldApplyCloud) {
        seedController.importCloudStateJson(cloudDoc.stateJson);
        if (cloudDoc.updatedAtMs > 0) {
          seedController.lastUpdatedAtMs = cloudDoc.updatedAtMs;
        }
        await seedController.saveLocalBackupNow();
      }
    }

    if (!mounted) return;
    widget.onAuthenticated(accountData);
  }

  Future<void> _submitLogin() async {
    if (_isBusy) return;
    final email = GeneratorController.toEnglishDigits(_emailCtrl.text.trim());
    final password = _passwordCtrl.text.trim();

    if (!_isValidEmail(email) || password.length < 6) {
      setState(() {
        _submitAttempted = true;
        _authErrorMessage = (password.isNotEmpty && password.length < 6)
            ? 'كلمة المرور يجب أن تكون 6 أرقام على الأقل'
            : null;
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _authErrorMessage = null;
    });

    final session = await FirebaseProjectService.signInWithEmailPassword(
      email: email,
      password: password,
    );

    if (!mounted) return;
    if (!session.success) {
      setState(() {
        _isBusy = false;
        _authErrorMessage = session.errorMessage;
      });
      return;
    }

    await _completeAuthenticatedSession(
      session: session,
    );
    if (mounted) {
      setState(() => _isBusy = false);
    }
  }

  Future<void> _openCreateAccount({String? initialGoogleEmail}) async {
    final existingEmailToLogin = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (createCtx) => CreateOwnerAccountScreen(
          initialGoogleEmail: initialGoogleEmail,
          onAccountCreated: (account) {
            Navigator.of(createCtx).pop();
            widget.onAuthenticated(account);
          },
        ),
      ),
    );
    if (!mounted ||
        existingEmailToLogin == null ||
        existingEmailToLogin.trim().isEmpty) {
      return;
    }
    final cleanExistingEmail = existingEmailToLogin.trim();
    setState(() {
      _emailCtrl.text = cleanExistingEmail;
      _authErrorMessage = null;
    });
    await _showExistingAccountPasswordDialog(cleanExistingEmail);
  }

  Future<void> _showExistingAccountPasswordDialog(String email) async {
    final pwdCtrl = TextEditingController();
    var obscure = true;
    var busy = false;
    String? dialogError;

    final signedInSession = await showDialog<FirebaseAuthSession>(
      context: context,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: StatefulBuilder(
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
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          AppBackButton(
                            onTap: () => Navigator.of(ctx).maybePop(),
                            size: 34,
                            iconSize: 19,
                            showBorder: true,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'تسجيل الدخول إلى حسابك',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'الحساب ($email) مسجل مسبقاً. أدخل كلمة المرور للدخول واسترجاع بياناتك:',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _AuthRoundedField(
                        controller: pwdCtrl,
                        label: 'كلمة المرور',
                        hint: 'أدخل كلمة المرور',
                        icon: Icons.lock_outline_rounded,
                        obscureText: obscure,
                        hasError: dialogError != null,
                        onToggleObscure: () =>
                            setDialogState(() => obscure = !obscure),
                        onChanged: (_) =>
                            setDialogState(() => dialogError = null),
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          dialogError!,
                          style: const TextStyle(
                            color: AppColors.dangerRed,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: FilledButton(
                          onPressed: busy
                              ? null
                              : () async {
                                  final pwd = pwdCtrl.text.trim();
                                  if (pwd.length < 6) {
                                    setDialogState(() {
                                      dialogError =
                                          'كلمة المرور يجب أن تكون 6 أرقام على الأقل';
                                    });
                                    return;
                                  }
                                  setDialogState(() {
                                    busy = true;
                                    dialogError = null;
                                  });
                                  final res = await FirebaseProjectService
                                      .signInWithEmailPassword(
                                    email: email,
                                    password: pwd,
                                  );
                                  if (!ctx.mounted) return;
                                  if (res.success) {
                                    Navigator.of(ctx).pop(res);
                                  } else {
                                    setDialogState(() {
                                      busy = false;
                                      dialogError = res.errorMessage ??
                                          'كلمة المرور غير صحيحة';
                                    });
                                  }
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: const StadiumBorder(),
                          ),
                          child: busy
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.3,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'تسجيل الدخول',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Center(
                        child: TextButton(
                          onPressed: busy
                              ? null
                              : () {
                                  Navigator.of(ctx).pop();
                                  _emailCtrl.text = email;
                                  _showForgotPasswordDialog();
                                },
                          child: const Text(
                            'هل نسيت كلمة السر؟',
                            style: TextStyle(
                              color: AppColors.primaryBlue,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );

    if (signedInSession != null && signedInSession.success && mounted) {
      setState(() => _isBusy = true);
      await _completeAuthenticatedSession(session: signedInSession);
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final recoveryCtrl = TextEditingController(
      text: _emailCtrl.text.trim(),
    );

    final sent = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: StatefulBuilder(
            builder: (ctx, setDialogState) {
              final text = recoveryCtrl.text.trim();
              final isReady = _isValidEmail(text);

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
                      Row(
                        children: [
                          AppBackButton(
                            onTap: () => Navigator.of(ctx).maybePop(),
                            size: 34,
                            iconSize: 19,
                            showBorder: true,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'استعادة كلمة السر',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'أدخل بريدك الإلكتروني لإرسال رابط استعادة كلمة السر.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _AuthRoundedField(
                        controller: recoveryCtrl,
                        label: 'البريد الإلكتروني',
                        hint: 'البريد الإلكتروني',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: FilledButton(
                          onPressed: isReady
                              ? () async {
                                  final (ok, err) = await FirebaseProjectService
                                      .sendPasswordResetEmail(email: text);
                                  if (!ctx.mounted) return;
                                  if (ok) {
                                    Navigator.of(ctx).pop(true);
                                  } else if (err != null) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(content: Text(err)),
                                    );
                                  }
                                }
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            disabledBackgroundColor: const Color(0xFF1E293B),
                            foregroundColor: Colors.white,
                            disabledForegroundColor: AppColors.textMuted,
                            elevation: 0,
                            shadowColor: Colors.transparent,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'إرسال رمز الاستعادة',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );

    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم إرسال رابط استعادة كلمة السر إلى بريدك الإلكتروني'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isBusy) return;
    final rawPicked = await SystemPlatformService.pickGoogleAccount();
    if (rawPicked == null) return;
    final pickedEmail =
        GeneratorController.toEnglishDigits(rawPicked.trim()).toLowerCase();
    if (!_isValidEmail(pickedEmail)) return;
    if (!mounted) return;

    setState(() {
      _isBusy = true;
      _authErrorMessage = null;
    });

    final session = await FirebaseProjectService.signInExistingGoogleAccount(
      email: pickedEmail,
    );
    final existing = await SystemPlatformService.loadOwnerAccount();

    if (!mounted) return;

    final hasExistingAccount = session.success &&
        (!session.isOfflineFallback ||
            (existing.isRegistered &&
                existing.email.trim().toLowerCase() ==
                    pickedEmail.trim().toLowerCase()));

    if (hasExistingAccount) {
      await _completeAuthenticatedSession(
        session: session,
      );
      if (mounted) {
        setState(() => _isBusy = false);
      }
      return;
    }

    // If there was a network error, show it instead of opening Create Account
    if (!session.success &&
        session.errorMessage != null &&
        session.errorMessage!.contains('الإنترنت')) {
      setState(() {
        _isBusy = false;
        _authErrorMessage = session.errorMessage;
      });
      return;
    }

    // Reliably check if the email already exists in Firebase (immune to Email Enumeration Protection)
    final alreadyRegistered =
        await FirebaseProjectService.probeEmailExistsInFirebase(pickedEmail);
    if (!mounted) return;
    if (alreadyRegistered) {
      setState(() {
        _isBusy = false;
        _emailCtrl.text = pickedEmail;
        _authErrorMessage = null;
      });
      await _showExistingAccountPasswordDialog(pickedEmail);
      return;
    }

    // Truly a new Google email -> open Create Account page with email pre-filled
    setState(() => _isBusy = false);
    await _openCreateAccount(initialGoogleEmail: pickedEmail);
  }

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    final keyboardBottom = view.viewInsets.bottom / view.devicePixelRatio;

    final emailText = _emailCtrl.text.trim();
    final emailError = _submitAttempted && !_isValidEmail(emailText);
    final passwordError =
        _submitAttempted && _passwordCtrl.text.trim().length < 6;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: AppColors.scaffoldBg,
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.primaryBlue.withValues(alpha: 0.20),
                    AppColors.scaffoldBg,
                    AppColors.scaffoldBg,
                  ],
                  stops: const [0.0, 0.42, 1.0],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  18,
                  20,
                  keyboardBottom > 0 ? keyboardBottom + 24 : 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // App Emblem
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.dangerRed.withValues(alpha: 0.35),
                          width: 1.4,
                        ),
                      ),
                      child: const ClipOval(
                        child: AppHeaderIcon(size: 76),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'تسجيل الدخول',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'سجّل الدخول إلى حسابك لإدارة المولدة والمشتركين',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Main Standard Login Card
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. البريد الإلكتروني
                          _AuthRoundedField(
                            controller: _emailCtrl,
                            label: 'البريد الإلكتروني',
                            hint: 'البريد الإلكتروني',
                            icon: Icons.mail_outline_rounded,
                            keyboardType: TextInputType.emailAddress,
                            hasError: emailError,
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 14),

                          // 2. كلمة المرور
                          _AuthRoundedField(
                            controller: _passwordCtrl,
                            label: 'كلمة المرور',
                            hint: 'أدخل 6 أرقام على الأقل',
                            icon: Icons.lock_outline_rounded,
                            obscureText: _obscurePassword,
                            hasError: passwordError,
                            onToggleObscure: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            onChanged: (_) =>
                                setState(() => _authErrorMessage = null),
                          ),
                          if (_authErrorMessage != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _authErrorMessage!,
                              style: const TextStyle(
                                color: AppColors.dangerRed,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),

                          // 3. زر تسجيل الدخول (solid blue only, zero glow/shadow)
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: FilledButton(
                              key: const ValueKey('standard_login_submit_btn'),
                              onPressed: _submitLogin,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primaryBlue,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shadowColor: Colors.transparent,
                                shape: const StadiumBorder(),
                              ),
                              child: const Text(
                                'تسجيل الدخول',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),

                          // 4. زر هل نسيت كلمة السر
                          Center(
                            child: TextButton(
                              onPressed: _showForgotPasswordDialog,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primaryBlue,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                              ),
                              child: const Text(
                                'هل نسيت كلمة السر؟',
                                style: TextStyle(
                                  color: AppColors.primaryBlue,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),

                          Row(
                            children: [
                              const Expanded(
                                child: Divider(
                                  color: AppColors.borderSubtle,
                                  thickness: 1,
                                ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'أو',
                                  style: TextStyle(
                                    color: AppColors.textMuted
                                        .withValues(alpha: 0.9),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const Expanded(
                                child: Divider(
                                  color: AppColors.borderSubtle,
                                  thickness: 1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // 5. الدخول بحساب جوجل (opens phone's Google emails)
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton(
                              key: const ValueKey('google_sign_in_btn'),
                              onPressed: _handleGoogleSignIn,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor: AppColors.scaffoldBg,
                                side: const BorderSide(
                                  color: Color(0xFF28354B),
                                  width: 1.2,
                                ),
                                shape: const StadiumBorder(),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  GoogleBrandIcon(size: 21),
                                  SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      'الدخول بحساب جوجل',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // 6. إنشاء حساب
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton(
                              key: const ValueKey('open_create_account_btn'),
                              onPressed: _openCreateAccount,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor: AppColors.primaryBlue
                                    .withValues(alpha: 0.10),
                                side: BorderSide(
                                  color: AppColors.primaryBlue
                                      .withValues(alpha: 0.60),
                                  width: 1.3,
                                ),
                                shape: const StadiumBorder(),
                              ),
                              child: const Text(
                                'إنشاء حساب',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Official 4-color vector Google "G" emblem rendered cleanly without external assets.
class GoogleBrandIcon extends StatelessWidget {
  final double size;

  const GoogleBrandIcon({super.key, this.size = 21});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _GoogleBrandIconPainter(),
      ),
    );
  }
}

class _GoogleBrandIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.19;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    canvas.drawArc(
      rect,
      -math.pi * 0.78,
      math.pi * 0.56,
      false,
      arcPaint(const Color(0xFFEA4335)),
    );
    canvas.drawArc(
      rect,
      math.pi * 0.78,
      math.pi * 0.44,
      false,
      arcPaint(const Color(0xFFFBBC05)),
    );
    canvas.drawArc(
      rect,
      math.pi * 0.22,
      math.pi * 0.56,
      false,
      arcPaint(const Color(0xFF34A853)),
    );
    canvas.drawArc(
      rect,
      -math.pi * 0.04,
      math.pi * 0.28,
      false,
      arcPaint(const Color(0xFF4285F4)),
    );

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          center.dx,
          center.dy - stroke * 0.46,
          radius + stroke * 0.48,
          stroke * 0.92,
        ),
        Radius.circular(stroke * 0.2),
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Create Account page containing:
/// 1. اسم المولدة
/// 2. اسم صاحب المولدة
/// 3. رقم هاتف صاحب المولدة (with note: سوف يظهر الرقم للمشتركين بالمولدة)
/// 4. البريد الإلكتروني
/// 5. كلمة المرور
/// 6. زر التسجيل بحساب جوجل (opens phone's Google accounts picker)
class CreateOwnerAccountScreen extends StatefulWidget {
  final ValueChanged<OwnerAccountData> onAccountCreated;
  final String? initialGoogleEmail;

  const CreateOwnerAccountScreen({
    super.key,
    required this.onAccountCreated,
    this.initialGoogleEmail,
  });

  @override
  State<CreateOwnerAccountScreen> createState() =>
      _CreateOwnerAccountScreenState();
}

class _CreateOwnerAccountScreenState extends State<CreateOwnerAccountScreen>
    with WidgetsBindingObserver {
  final TextEditingController _stationNameCtrl = TextEditingController();
  final TextEditingController _ownerNameCtrl = TextEditingController();
  final TextEditingController _ownerPhoneCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();

  final FocusNode _phoneFocusNode = FocusNode();
  bool _phoneExited = false;
  bool _obscurePassword = true;
  bool _googleEmailPicked = false;
  bool _submitAttempted = false;
  bool _isBusy = false;
  String? _authErrorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _phoneFocusNode.addListener(_onPhoneFocusChanged);
    final initialEmail = widget.initialGoogleEmail?.trim() ?? '';
    if (initialEmail.isNotEmpty) {
      _emailCtrl.text = initialEmail;
      _googleEmailPicked = true;
    }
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

  Future<void> _handleGoogleSignUp() async {
    if (_isBusy) return;
    final rawPicked = await SystemPlatformService.pickGoogleAccount();
    if (rawPicked == null) return;
    final pickedEmail =
        GeneratorController.toEnglishDigits(rawPicked.trim()).toLowerCase();
    if (!_isValidEmail(pickedEmail)) return;
    if (!mounted) return;

    setState(() {
      _isBusy = true;
      _authErrorMessage = null;
    });

    // 1. If this Google email already has a Google-bridged account, sign in directly & restore data!
    final existingSession =
        await FirebaseProjectService.signInExistingGoogleAccount(
      email: pickedEmail,
    );
    final savedLocal = await SystemPlatformService.loadOwnerAccount();
    if (!mounted) return;

    final hasExistingGoogleAccount = existingSession.success &&
        (!existingSession.isOfflineFallback ||
            (savedLocal.isRegistered &&
                savedLocal.email.trim().toLowerCase() ==
                    pickedEmail.trim().toLowerCase()));

    if (hasExistingGoogleAccount) {
      final (cloudDoc, refreshedToken) =
          await FirebaseProjectService.fetchStationDocument(
        uid: existingSession.uid,
        idToken: existingSession.idToken,
        refreshToken: existingSession.refreshToken,
      );
      if (!mounted) return;
      final activeToken = (refreshedToken != null && refreshedToken.isNotEmpty)
          ? refreshedToken
          : existingSession.idToken;
      final cleanEmail = GeneratorController.toEnglishDigits(pickedEmail.trim());
      final localPart = cleanEmail.split('@').first.trim();
      final resolvedStation =
          (cloudDoc != null && cloudDoc.stationName.trim().isNotEmpty)
              ? cloudDoc.stationName.trim()
              : (savedLocal.stationName.trim().isNotEmpty
                  ? savedLocal.stationName
                  : 'إدارة المولدة');
      final resolvedManager =
          (cloudDoc != null && cloudDoc.managerName.trim().isNotEmpty)
              ? cloudDoc.managerName.trim()
              : (savedLocal.managerName.trim().isNotEmpty
                  ? savedLocal.managerName
                  : (localPart.isNotEmpty ? localPart : 'صاحب المولدة'));
      final resolvedPhone =
          (cloudDoc != null && cloudDoc.ownerPhone.trim().isNotEmpty)
              ? cloudDoc.ownerPhone.trim()
              : savedLocal.ownerPhone;

      await SystemPlatformService.saveOwnerAccount(
        stationName: resolvedStation,
        managerName: resolvedManager,
        ownerPhone: resolvedPhone,
        email: cleanEmail,
        uid: existingSession.uid,
        idToken: activeToken,
        refreshToken: existingSession.refreshToken,
      );

      final restoredAccount = OwnerAccountData(
        isRegistered: true,
        stationName: resolvedStation,
        managerName: resolvedManager,
        ownerPhone: resolvedPhone,
        email: cleanEmail,
        uid: existingSession.uid,
        idToken: activeToken,
        refreshToken: existingSession.refreshToken,
      );

      if (cloudDoc != null && cloudDoc.stateJson.trim().isNotEmpty) {
        final seedCtrl = GeneratorController()
          ..applyInitialOwnerAccount(restoredAccount);
        seedCtrl.importCloudStateJson(cloudDoc.stateJson);
        if (cloudDoc.updatedAtMs > 0) {
          seedCtrl.lastUpdatedAtMs = cloudDoc.updatedAtMs;
        }
        await seedCtrl.saveLocalBackupNow();
      }

      if (!mounted) return;
      setState(() => _isBusy = false);
      widget.onAccountCreated(restoredAccount);
      return;
    }

    // 2. Check if this email already exists in Firebase with a custom password
    final alreadyRegistered =
        await FirebaseProjectService.probeEmailExistsInFirebase(pickedEmail);
    if (!mounted) return;
    if (alreadyRegistered) {
      setState(() => _isBusy = false);
      Navigator.of(context).pop(pickedEmail);
      return;
    }

    // 3. Brand-new Google email: fill email, clear password, hide password field
    setState(() {
      _isBusy = false;
      _emailCtrl.text = pickedEmail;
      _passwordCtrl.clear();
      _googleEmailPicked = true;
    });
  }

  Future<void> _submitCreateAccount() async {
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

    final passwordOk = _googleEmailPicked || password.length >= 6;
    final isValid = station.isNotEmpty &&
        owner.isNotEmpty &&
        _isValidElevenDigitPhone(phone) &&
        _isValidEmail(email) &&
        passwordOk;

    if (!isValid) {
      if (phone.isNotEmpty && !_isValidElevenDigitPhone(phone)) {
        _phoneFocusNode.unfocus();
        _phoneExited = true;
      }
      setState(() {
        _submitAttempted = true;
        _authErrorMessage =
            (!_googleEmailPicked && password.isNotEmpty && password.length < 6)
                ? 'كلمة المرور يجب أن تكون 6 أرقام على الأقل'
                : null;
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _authErrorMessage = null;
    });

    final session = (_googleEmailPicked && password.isEmpty)
        ? await FirebaseProjectService.authenticateGoogleAccount(email: email)
        : await FirebaseProjectService.signUpWithEmailPassword(
            email: email,
            password: password,
          );

    if (!mounted) return;
    if (!session.success) {
      if (session.errorMessage != null &&
          (session.errorMessage!.contains('مسجل مسبقاً') ||
              session.errorMessage!.contains('مسجل بكلمة مرور'))) {
        Navigator.of(context).pop(email);
        return;
      }
      setState(() {
        _isBusy = false;
        _authErrorMessage = session.errorMessage;
      });
      return;
    }

    // Safety guard: check if Cloud Firestore already has data for this UID so we NEVER overwrite existing subscribers!
    final (existingCloudDoc, refreshedToken) =
        await FirebaseProjectService.fetchStationDocument(
      uid: session.uid,
      idToken: session.idToken,
      refreshToken: session.refreshToken,
    );
    final activeToken = (refreshedToken != null && refreshedToken.isNotEmpty)
        ? refreshedToken
        : session.idToken;
    final resolvedStation = (existingCloudDoc != null &&
            existingCloudDoc.stationName.trim().isNotEmpty)
        ? existingCloudDoc.stationName.trim()
        : station;
    final resolvedOwner = (existingCloudDoc != null &&
            existingCloudDoc.managerName.trim().isNotEmpty)
        ? existingCloudDoc.managerName.trim()
        : owner;
    final resolvedPhone = (existingCloudDoc != null &&
            existingCloudDoc.ownerPhone.trim().isNotEmpty)
        ? existingCloudDoc.ownerPhone.trim()
        : phone;

    await SystemPlatformService.saveOwnerAccount(
      stationName: resolvedStation,
      managerName: resolvedOwner,
      ownerPhone: resolvedPhone,
      email: email,
      uid: session.uid,
      idToken: activeToken,
      refreshToken: session.refreshToken,
    );

    final accountData = OwnerAccountData(
      isRegistered: true,
      stationName: resolvedStation,
      managerName: resolvedOwner,
      ownerPhone: resolvedPhone,
      email: email,
      uid: session.uid,
      idToken: activeToken,
      refreshToken: session.refreshToken,
    );

    final seedController = GeneratorController()
      ..applyInitialOwnerAccount(accountData);

    if (existingCloudDoc != null && existingCloudDoc.stateJson.trim().isNotEmpty) {
      seedController.importCloudStateJson(existingCloudDoc.stateJson);
      if (existingCloudDoc.updatedAtMs > 0) {
        seedController.lastUpdatedAtMs = existingCloudDoc.updatedAtMs;
      }
      await seedController.saveLocalBackupNow();
    } else {
      await seedController.saveLocalBackupNow();
      await FirebaseProjectService.saveCompactStationDocument(
        uid: session.uid,
        idToken: activeToken,
        refreshToken: session.refreshToken,
        email: email,
        stationName: resolvedStation,
        managerName: resolvedOwner,
        ownerPhone: resolvedPhone,
        updatedAtMs: DateTime.now().millisecondsSinceEpoch,
        compactStateJson: seedController.exportCompactCloudJson(),
      );
    }

    if (!mounted) return;
    setState(() => _isBusy = false);

    widget.onAccountCreated(accountData);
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
    final phoneError = (_submitAttempted && phoneText.isEmpty) ||
        ((_phoneExited || _submitAttempted) && phoneInvalid);
    final emailError =
        _submitAttempted && !_isValidEmail(_emailCtrl.text.trim());
    final passwordError = _submitAttempted &&
        !_googleEmailPicked &&
        _passwordCtrl.text.trim().length < 6;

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
                        'إنشاء حساب',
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
                  _AuthRoundedField(
                    controller: _stationNameCtrl,
                    label: 'اسم المولدة',
                    hint: 'اسم المولدة',
                    icon: Icons.bolt_rounded,
                    hasError: stationEmptyError,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  _AuthRoundedField(
                    controller: _ownerNameCtrl,
                    label: 'اسم صاحب المولدة',
                    hint: 'اسم صاحب المولدة',
                    icon: Icons.person_rounded,
                    hasError: ownerEmptyError,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  _AuthRoundedField(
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
                  _AuthRoundedField(
                    controller: _emailCtrl,
                    label: 'البريد الإلكتروني',
                    hint: 'البريد الإلكتروني',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    hasError: emailError,
                    onChanged: (_) => setState(() => _googleEmailPicked = false),
                  ),
                  if (!_googleEmailPicked) ...[
                    const SizedBox(height: 14),
                    _AuthRoundedField(
                      controller: _passwordCtrl,
                      label: 'كلمة المرور',
                      hint: 'أدخل 6 أرقام على الأقل',
                      icon: Icons.lock_outline_rounded,
                      obscureText: _obscurePassword,
                      hasError: passwordError,
                      onToggleObscure: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                      onChanged: (_) =>
                          setState(() => _authErrorMessage = null),
                    ),
                  ],
                  if (_authErrorMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _authErrorMessage!,
                      style: const TextStyle(
                        color: AppColors.dangerRed,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  if (!_googleEmailPicked) ...[
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        key: const ValueKey('create_account_google_btn'),
                        onPressed: _handleGoogleSignUp,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: AppColors.scaffoldBg,
                          side: const BorderSide(
                            color: Color(0xFF28354B),
                            width: 1.2,
                          ),
                          shape: const StadiumBorder(),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            GoogleBrandIcon(size: 21),
                            SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                'التسجيل بحساب جوجل',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _submitCreateAccount,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'إنشاء حساب',
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthRoundedField extends StatelessWidget {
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

  const _AuthRoundedField({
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
