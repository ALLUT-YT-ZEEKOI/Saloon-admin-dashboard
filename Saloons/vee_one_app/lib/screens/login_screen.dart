import '../models/salon_profile.dart';
import '../store/salon_store.dart';
import 'registration_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/vee_logo.dart';

class LoginScreen extends StatefulWidget {
  final SalonStore store;
  final void Function(String username, String role) onLogin;

  const LoginScreen({
    super.key,
    required this.onLogin,
    required this.store,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _userFocus = FocusNode();
  final _passFocus = FocusNode();

  late final AnimationController _animCtrl;
  late final Animation<double> _headerFade;
  late final Animation<Offset> _headerSlide;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;
  late final Animation<double> _footerFade;

  bool _obscure = true;
  bool _remember = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _headerFade = CurvedAnimation(
      parent: _animCtrl,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _headerSlide = Tween<Offset>(
      begin: const Offset(0, -0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animCtrl,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
      ),
    );
    _cardFade = CurvedAnimation(
      parent: _animCtrl,
      curve: const Interval(0.2, 0.8, curve: Curves.easeOut),
    );
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animCtrl,
        curve: const Interval(0.2, 0.85, curve: Curves.easeOutCubic),
      ),
    );
    _footerFade = CurvedAnimation(
      parent: _animCtrl,
      curve: const Interval(0.45, 1.0, curve: Curves.easeOut),
    );

    _userCtrl.addListener(_onTextChanged);
    _userFocus.addListener(_onTextChanged);
    _passFocus.addListener(_onTextChanged);
    _animCtrl.forward();
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _userCtrl.removeListener(_onTextChanged);
    _userFocus.removeListener(_onTextChanged);
    _passFocus.removeListener(_onTextChanged);
    _userCtrl.dispose();
    _passCtrl.dispose();
    _userFocus.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  String _displayNameFromInput(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Partner';
    final base = trimmed.contains('@') ? trimmed.split('@').first : trimmed;
    final clean = base.replaceAll(RegExp(r'[._\-]+'), ' ').trim();
    if (clean.isEmpty) return 'Partner';
    return clean
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    await Future.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    final profile = widget.store.profile;
    final identifier = _userCtrl.text.trim();
    final matches = profile != null && (identifier.toLowerCase() == profile.email ||
        identifier.replaceAll(RegExp(r'[\s()-]'), '') == profile.phone);
    final name = matches ? profile.owner : _displayNameFromInput(identifier);
    widget.store.rememberUser(_remember ? name : null);
    widget.onLogin(name, 'Salon Partner');
  }

  void _showForgotPasswordSheet() {
    final resetCtrl = TextEditingController(text: _userCtrl.text);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          14,
          24,
          MediaQuery.viewInsetsOf(ctx).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.goldBorder),
              ),
              child: const Icon(
                Icons.lock_reset_rounded,
                color: AppColors.gold,
                size: 24,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Reset your password',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Enter your registered email or mobile number and we will send a password reset link.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.muted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: resetCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'Email or mobile number',
                prefixIcon: Icon(
                  Icons.alternate_email_rounded,
                  size: 19,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Prototype mode: reset link flow ready for backend integration.',
                    ),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Send reset link'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _registerSalon() async {
    FocusScope.of(context).unfocus();
    _formKey.currentState?.reset();
    if (widget.store.profile != null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('A salon is already set up here. Sign in to edit it in Settings.'),
      ));
      return;
    }
    final saved = await Navigator.push<SalonProfile>(context, MaterialPageRoute<SalonProfile>(
      builder: (_) => RegistrationScreen(store: widget.store),
    ));
    if (!mounted || saved == null) return;
    _userCtrl.text = saved.email;
    _passCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${saved.name} saved on this device.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final busy = _submitting;
    final screenWidth = MediaQuery.sizeOf(context).width;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            // Layered soft white-to-cream luxury editorial backdrop
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white,
                      Color(0xFFFEFCF9),
                      AppColors.cream,
                    ],
                    stops: [0.0, 0.58, 1.0],
                  ),
                ),
              ),
            ),

            // Architectural soft plum & blush radial washes
            Positioned(
              top: -90,
              right: -70,
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.085),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 40,
              left: -100,
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.goldLight.withValues(alpha: 0.16),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            // Subtle geometric arc accent at the top edge
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 200,
              child: IgnorePointer(
                child: CustomPaint(painter: _SubtleHeaderArcsPainter()),
              ),
            ),

            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth > 540 ? 36 : 20,
                    vertical: 20,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Brand Header on crisp white canvas
                        SlideTransition(
                          position: _headerSlide,
                          child: FadeTransition(
                            opacity: _headerFade,
                            child: Column(
                              children: [
                                // Partner portal micro-badge
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: AppColors.primaryBorder,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: const BoxDecoration(
                                          color: AppColors.gold,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      const Text(
                                        'SALON PARTNER PORTAL',
                                        style: TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // Brand Icon + Wordmark Lockup
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const BrandBadge(
                                      size: 46,
                                      darkSurface: false,
                                    ),
                                    const SizedBox(width: 12),
                                    const Flexible(
                                      child: FindMyStyleWordmark(
                                        height: 33,
                                        light: false,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'One smart workspace for every salon, studio & spa',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w500,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Elevated Pure-White Sign-In Card
                        SlideTransition(
                          position: _cardSlide,
                          child: FadeTransition(
                            opacity: _cardFade,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                  color: const Color(0xFFEEE5DA),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.06),
                                    blurRadius: 36,
                                    offset: const Offset(0, 16),
                                  ),
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.025),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    const Text(
                                      'Sign in',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.ink,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Manage bookings, walk-ins and clients.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: AppColors.muted,
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 22),

                                    // Email or Mobile Input
                                    _FieldLabel(
                                      label: 'Email or mobile number',
                                      focused: _userFocus.hasFocus,
                                    ),
                                    const SizedBox(height: 7),
                                    _PremiumField(
                                      focused: _userFocus.hasFocus,
                                      child: TextFormField(
                                        controller: _userCtrl,
                                        focusNode: _userFocus,
                                        keyboardType: TextInputType.emailAddress,
                                        textInputAction: TextInputAction.next,
                                        onFieldSubmitted: (_) => _passFocus.requestFocus(),
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.ink,
                                        ),
                                        decoration: InputDecoration(
                                          filled: false,
                                          hintText: 'partner@yoursalon.com',
                                          hintStyle: const TextStyle(
                                            color: AppColors.faint,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w400,
                                          ),
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          errorBorder: InputBorder.none,
                                          focusedErrorBorder: InputBorder.none,
                                          contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 15,
                                          ),
                                          prefixIcon: Icon(
                                            Icons.alternate_email_rounded,
                                            size: 20,
                                            color: _userFocus.hasFocus
                                                ? AppColors.primary
                                                : AppColors.muted,
                                          ),
                                          suffixIcon: _userCtrl.text.isNotEmpty
                                              ? IconButton(
                                                  tooltip: 'Clear',
                                                  onPressed: () => _userCtrl.clear(),
                                                  icon: const Icon(
                                                    Icons.close_rounded,
                                                    size: 18,
                                                    color: AppColors.faint,
                                                  ),
                                                )
                                              : null,
                                        ),
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                                ? 'Enter your email or mobile number'
                                                : null,
                                      ),
                                    ),
                                    const SizedBox(height: 16),

                                    // Password Input
                                    _FieldLabel(
                                      label: 'Password',
                                      focused: _passFocus.hasFocus,
                                    ),
                                    const SizedBox(height: 7),
                                    _PremiumField(
                                      focused: _passFocus.hasFocus,
                                      child: TextFormField(
                                        controller: _passCtrl,
                                        focusNode: _passFocus,
                                        obscureText: _obscure,
                                        textInputAction: TextInputAction.done,
                                        onFieldSubmitted: (_) => _submit(),
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.ink,
                                          letterSpacing: 0.4,
                                        ),
                                        decoration: InputDecoration(
                                          filled: false,
                                          hintText: 'Enter your password',
                                          hintStyle: const TextStyle(
                                            color: AppColors.faint,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w400,
                                            letterSpacing: 0,
                                          ),
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          errorBorder: InputBorder.none,
                                          focusedErrorBorder: InputBorder.none,
                                          contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 15,
                                          ),
                                          prefixIcon: Icon(
                                            Icons.lock_outline_rounded,
                                            size: 20,
                                            color: _passFocus.hasFocus
                                                ? AppColors.primary
                                                : AppColors.muted,
                                          ),
                                          suffixIcon: IconButton(
                                            tooltip: _obscure
                                                ? 'Show password'
                                                : 'Hide password',
                                            onPressed: () =>
                                                setState(() => _obscure = !_obscure),
                                            icon: Icon(
                                              _obscure
                                                  ? Icons.visibility_outlined
                                                  : Icons.visibility_off_outlined,
                                              size: 20,
                                              color: AppColors.muted,
                                            ),
                                          ),
                                        ),
                                        validator: (v) =>
                                            (v == null || v.trim().length < 4)
                                                ? 'Enter at least 4 characters'
                                                : null,
                                      ),
                                    ),
                                    const SizedBox(height: 10),

                                    // Remember me + Forgot password
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        InkWell(
                                          borderRadius: BorderRadius.circular(8),
                                          onTap: () =>
                                              setState(() => _remember = !_remember),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 4,
                                              horizontal: 2,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                AnimatedContainer(
                                                  duration: const Duration(
                                                    milliseconds: 160,
                                                  ),
                                                  width: 19,
                                                  height: 19,
                                                  decoration: BoxDecoration(
                                                    color: _remember
                                                        ? AppColors.primary
                                                        : Colors.white,
                                                    borderRadius:
                                                        BorderRadius.circular(6),
                                                    border: Border.all(
                                                      color: _remember
                                                          ? AppColors.primary
                                                          : AppColors.line,
                                                      width: 1.5,
                                                    ),
                                                  ),
                                                  child: _remember
                                                      ? const Icon(
                                                          Icons.check_rounded,
                                                          size: 13.5,
                                                          color: Colors.white,
                                                        )
                                                      : null,
                                                ),
                                                const SizedBox(width: 8),
                                                const Text(
                                                  'Keep me signed in',
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w500,
                                                    color: AppColors.ink2,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: busy
                                              ? null
                                              : _showForgotPasswordSheet,
                                          style: TextButton.styleFrom(
                                            foregroundColor: AppColors.gold,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 4,
                                            ),
                                            minimumSize: Size.zero,
                                            tapTargetSize:
                                                MaterialTapTargetSize.shrinkWrap,
                                          ),
                                          child: const Text(
                                            'Forgot password?',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),

                                    // Elevated Plum Gradient Primary CTA
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            Color(0xFF4C2860),
                                            AppColors.primary,
                                            Color(0xFF2D163A),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.primary
                                                .withValues(alpha: 0.28),
                                            blurRadius: 18,
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(16),
                                          onTap: busy ? null : _submit,
                                          child: SizedBox(
                                            height: 54,
                                            child: Center(
                                              child: _submitting
                                                  ? const SizedBox(
                                                      width: 22,
                                                      height: 22,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2.3,
                                                        color: AppColors.cream,
                                                      ),
                                                    )
                                                  : const Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment.center,
                                                      children: [
                                                        Text(
                                                          'Sign in',
                                                          style: TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 15,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            letterSpacing: 0.2,
                                                          ),
                                                        ),
                                                        SizedBox(width: 8),
                                                        Icon(
                                                          Icons
                                                              .arrow_forward_rounded,
                                                          size: 19,
                                                          color: AppColors
                                                              .goldLight,
                                                        ),
                                                      ],
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Footer Feature Strip + Register Link
                        FadeTransition(
                          opacity: _footerFade,
                          child: Column(
                            children: [
                              const Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 14,
                                runSpacing: 8,
                                children: [
                                  _TrustPill(
                                    icon: Icons.event_available_rounded,
                                    label: 'Bookings',
                                  ),
                                  _TrustPill(
                                    icon: Icons.groups_rounded,
                                    label: 'Clients',
                                  ),
                                  _TrustPill(
                                    icon: Icons.hourglass_top_rounded,
                                    label: 'Queue',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const Text(
                                    'New salon on FindMyStyle? ',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: busy ? null : _registerSalon,
                                    child: const Text(
                                      'Register your salon',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                        decoration: TextDecoration.underline,
                                        decorationColor: AppColors.goldLight,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  final bool focused;

  const _FieldLabel({required this.label, required this.focused});

  @override
  Widget build(BuildContext context) {
    return AnimatedDefaultTextStyle(
      duration: const Duration(milliseconds: 160),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: focused ? AppColors.primary : AppColors.ink2,
        letterSpacing: 0.1,
      ),
      child: Text(label),
    );
  }
}

class _PremiumField extends StatelessWidget {
  final bool focused;
  final Widget child;

  const _PremiumField({required this.focused, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: focused ? Colors.white : const Color(0xFFF9F5F0),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: focused ? AppColors.primary : const Color(0xFFEAE0D5),
          width: focused ? 1.6 : 1.0,
        ),
        boxShadow: focused
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

class _TrustPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _TrustPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: const Color(0xFFECE2D6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: AppColors.gold),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink2,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubtleHeaderArcsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.045)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final paint2 = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.09)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(
      Offset(size.width * 0.92, -size.height * 0.15),
      size.width * 0.52,
      paint1,
    );
    canvas.drawCircle(
      Offset(size.width * 0.92, -size.height * 0.15),
      size.width * 0.68,
      paint2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
