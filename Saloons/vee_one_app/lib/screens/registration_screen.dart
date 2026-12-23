import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/salon_profile.dart';
import '../store/salon_store.dart';
import '../theme/app_theme.dart';
import '../widgets/vee_logo.dart';

class RegistrationScreen extends StatefulWidget {
  final SalonStore store;
  const RegistrationScreen({super.key, required this.store});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final form = GlobalKey<FormState>();
  final scroll = ScrollController();
  late final original = widget.store.profile;
  late final name = TextEditingController(text: original?.name);
  late final locality = TextEditingController(text: original?.locality);
  late final city = TextEditingController(text: original?.city);
  late final owner = TextEditingController(text: original?.owner);
  late final phone = TextEditingController(text: original?.phone);
  late final email = TextEditingController(text: original?.email);
  late String type = original?.type ?? SalonProfile.types.first;
  bool contact = false, saving = false;

  @override
  void dispose() {
    for (final c in [name, locality, city, owner, phone, email]) {
      c.dispose();
    }
    scroll.dispose();
    super.dispose();
  }

  void step(bool next) {
    FocusScope.of(context).unfocus();
    scroll.jumpTo(0);
    setState(() => contact = next);
  }

  Future<void> submit() async {
    if (saving || !form.currentState!.validate()) return;
    if (!contact) {
      step(true);
      return;
    }
    FocusScope.of(context).unfocus();
    final profile = SalonProfile(
      name: name.text.trim(),
      type: type,
      locality: locality.text.trim(),
      city: city.text.trim(),
      owner: owner.text.trim(),
      phone: phone.text.replaceAll(RegExp(r'[\s()-]'), ''),
      email: email.text.trim().toLowerCase(),
    );
    setState(() => saving = true);
    final ok = await widget.store.saveProfile(profile);
    if (!mounted) return;
    if (!ok) {
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your profile. Please try again.'),
        ),
      );
      return;
    }
    setState(() => saving = false);
    Navigator.pop(context, profile);
  }

  Widget field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    String? hint,
    String? Function(String)? validate,
    bool last = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboard,
      textCapitalization: keyboard == null
          ? TextCapitalization.words
          : TextCapitalization.none,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      onFieldSubmitted: last ? (_) => submit() : null,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      inputFormatters: [
        LengthLimitingTextInputFormatter(
          keyboard == TextInputType.phone ? 24 : 120,
        ),
      ],
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20, color: AppColors.primary),
        errorMaxLines: 2,
      ),
      validator: (raw) {
        final value = raw?.trim() ?? '';
        if (value.isEmpty) return 'Enter ${label.toLowerCase()}';
        return validate?.call(value);
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final editing = original != null;
    const bounds = BoxConstraints(maxWidth: 580);
    return PopScope<SalonProfile>(
      canPop: !contact && !saving,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && !saving && contact) step(false);
      },
      child: Scaffold(
        backgroundColor: AppColors.cream,
        appBar: AppBar(
          title: Text(editing ? 'Edit salon profile' : 'Register your salon'),
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: saving
                ? null
                : () {
                    if (contact) {
                      step(false);
                    } else {
                      Navigator.pop(context);
                    }
                  },
          ),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: bounds,
            child: ListView(
              controller: scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, Color(0xff79375e)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const BrandBadge(size: 40, darkSurface: true),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              contact ? name.text.trim() : 'FindMyStyle',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                fontSize: 17,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            contact ? '2 of 2' : '1 of 2',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          for (int i = 0; i < 2; i++)
                            Expanded(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                height: 4,
                                margin: EdgeInsets.only(left: i == 1 ? 6 : 0),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  color: i == 0 || contact
                                      ? const Color(0xffffcfb5)
                                      : Colors.white24,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        contact ? 'Contact details' : 'Salon details',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          fontSize: 23,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        contact
                            ? 'Add the person who manages this location.'
                            : 'Tell us about your business and where it’s located.',
                        style: const TextStyle(
                          color: Color(0xfff5e4ef),
                          height: 1.45,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 4),
                    child: Form(
                      key: form,
                      child: Column(
                        key: ValueKey(contact),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!contact) ...[
                            field(
                              name,
                              'Salon name',
                              Icons.storefront_outlined,
                            ),
                            const Text(
                              'Business type',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              runSpacing: 3,
                              children: [
                                for (final t in SalonProfile.types)
                                  ChoiceChip(
                                    label: Text(t),
                                    selected: type == t,
                                    onSelected: (_) => setState(() => type = t),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            field(
                              locality,
                              'Street or locality',
                              Icons.location_on_outlined,
                            ),
                            field(
                              city,
                              'City or town',
                              Icons.location_city_rounded,
                              last: true,
                            ),
                          ] else ...[
                            field(owner, 'Full name', Icons.person_outline),
                            field(
                              phone,
                              'Mobile number',
                              Icons.phone_outlined,
                              keyboard: TextInputType.phone,
                              hint: '+91',
                              validate: (s) =>
                                  RegExp(r'^\+?[0-9]{7,15}$').hasMatch(
                                    s.replaceAll(RegExp(r'[\s()-]'), ''),
                                  )
                                  ? null
                                  : 'Enter a valid mobile number',
                            ),
                            field(
                              email,
                              'Email address',
                              Icons.alternate_email_rounded,
                              keyboard: TextInputType.emailAddress,
                              last: true,
                              validate: (s) =>
                                  RegExp(
                                    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                  ).hasMatch(s)
                                  ? null
                                  : 'Enter a valid email address',
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (contact)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                    leading: const Icon(Icons.storefront_outlined),
                    title: Text(type),
                    subtitle: Text(
                      '${locality.text.trim()}, ${city.text.trim()}',
                    ),
                    trailing: TextButton(
                      onPressed: saving ? null : () => step(false),
                      child: const Text('Edit'),
                    ),
                  ),
                const Padding(
                  padding: EdgeInsets.all(6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColors.muted,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Your salon profile is saved on this device only. Online accounts and public listings are unavailable.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                            height: 1.5,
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
        bottomNavigationBar: SafeArea(
          top: false,
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: bounds,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: saving ? null : submit,
                  icon: Icon(
                    contact ? Icons.check_rounded : Icons.arrow_forward_rounded,
                  ),
                  label: Text(
                    saving
                        ? 'Saving…'
                        : contact
                        ? (editing ? 'Save changes' : 'Save salon profile')
                        : 'Continue',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
