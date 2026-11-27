import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mnd_shop/core/locale/vendor_ta_fallback.dart';
import 'package:mnd_shop/core/utils/user_facing_error.dart';
import 'package:mnd_shop/features/jobs/data/vendor_jobs_repository.dart';
import 'package:mnd_shop/features/jobs/domain/job_constants.dart';
import 'package:mnd_shop/features/jobs/domain/job_listing.dart';
import 'package:mnd_shop/features/products/presentation/providers/vendor_session_store_providers.dart';
import 'package:mnd_shop/features/products/presentation/widgets/vendor_products_ui.dart';

class JobFormPage extends ConsumerStatefulWidget {
  const JobFormPage({super.key});

  @override
  ConsumerState<JobFormPage> createState() => _JobFormPageState();
}

class _JobFormPageState extends ConsumerState<JobFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _title = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _salary = TextEditingController();
  final TextEditingController _location = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _whatsapp = TextEditingController();

  String _type = JobConstants.jobTypes.first;
  int _laborCount = 1;
  File? _imageFile;
  DateTime? _startDate;
  DateTime? _endDate;
  DateTime? _applyDeadline;

  bool _submitting = false;
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _prefillFromVendor();
      }
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _salary.dispose();
    _location.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    super.dispose();
  }

  String _vTxt(BuildContext context, {required String en, required String si}) {
    final String languageCode = Localizations.localeOf(context).languageCode;
    if (languageCode == 'si') {
      return si;
    }
    if (languageCode == 'ta') {
      return vendorTamilFallback(en);
    }
    return en;
  }

  void _prefillFromVendor() {
    if (_prefilled) {
      return;
    }
    final Map<String, dynamic>? doc =
        ref.read(vendorAccountDocDataProvider).valueOrNull;
    if (doc != null) {
      final String phone = (doc['phone'] as String?)?.trim() ?? '';
      final String whatsapp = (doc['whatsapp'] as String?)?.trim() ?? '';
      final String city = (doc['city'] as String?)?.trim() ?? '';
      if (_phone.text.isEmpty && phone.isNotEmpty) {
        _phone.text = phone;
      }
      if (_whatsapp.text.isEmpty && whatsapp.isNotEmpty) {
        _whatsapp.text = whatsapp;
      }
      if (_location.text.isEmpty && city.isNotEmpty) {
        _location.text = city;
      }
    }
    _prefilled = true;
  }

  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? file = await picker.pickImage(
      source: source,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (file != null) {
      setState(() => _imageFile = File(file.path));
    }
  }

  Future<void> _pickDate({
    required BuildContext context,
    required DateTime initialDate,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate.isBefore(now) ? now : initialDate,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  Future<void> _pickDeadlineDateTime() async {
    final DateTime now = DateTime.now();
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _applyDeadline ?? now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) {
      return;
    }

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: _applyDeadline != null
          ? TimeOfDay(
              hour: _applyDeadline!.hour,
              minute: _applyDeadline!.minute,
            )
          : const TimeOfDay(hour: 17, minute: 0),
    );

    final TimeOfDay finalTime =
        pickedTime ?? const TimeOfDay(hour: 23, minute: 59);
    setState(() {
      _applyDeadline = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        finalTime.hour,
        finalTime.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _submitting = true);
    try {
      final String shopName = ref.read(vendorShopDisplayNameProvider);
      final JobListing draft = JobListing(
        id: '',
        title: _title.text.trim(),
        description: _description.text.trim(),
        type: _type,
        category: _type,
        availableLaborCount: _laborCount,
        salary: _salary.text.trim(),
        location: _location.text.trim(),
        companyName: shopName.isNotEmpty ? shopName : 'Shop',
        contactPhone: _phone.text.trim(),
        whatsapp: _whatsapp.text.trim(),
        startDate: _startDate,
        endDate: _endDate,
        applyDeadline: _applyDeadline,
        deadline: _applyDeadline,
        posterType: 'shop',
        status: JobConstants.statusPending,
        userId: '',
        createdAt: DateTime.now(),
      );

      await ref.read(vendorJobsRepositoryProvider).submitJob(
            draft: draft,
            imageFile: _imageFile,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _vTxt(
                context,
                en: 'Job submitted for admin approval!',
                si: 'රැකියාව admin අනුමැතිය සඳහා යොමු කරන ලදී!',
              ),
            ),
            backgroundColor: const Color(0xFF15803D),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              userFacingError(
                e,
                fallback: _vTxt(
                  context,
                  en: 'Could not post job. Try again.',
                  si: 'රැකියාව පළ කළ නොහැක. නැවත උත්සාහ කරන්න.',
                ),
              ),
            ),
            backgroundColor: const Color(0xFFB91C1C),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  String _formatDateTime(DateTime dt) {
    final String time =
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    return '${_formatDate(dt)} at $time';
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      backgroundColor: VendorProductsTheme.canvas(context),
      appBar: AppBar(
        title: Text(_vTxt(context, en: 'Post a Job', si: 'රැකියාවක් පළ කරන්න')),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
          children: <Widget>[
            // Admin review banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.verified_user_outlined,
                    color: Color(0xFF2563EB),
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _vTxt(
                        context,
                        en:
                            'Job listings require admin approval before becoming visible to applicants.',
                        si:
                            'අයදුම්කරුවන්ට පෙනෙන්නට පෙර admin අනුමැතිය අවශ්‍ය වේ.',
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodyMedium?.color,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Flyer / Job Photo
            Text(
              _vTxt(
                context,
                en: 'Job Flyer / Image (Optional)',
                si: 'පත්‍රිකාව / ඡායාරූපය (අවශ්‍ය නම්)',
              ),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => _pickImage(ImageSource.gallery),
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.dividerColor.withValues(alpha: 0.3),
                  ),
                ),
                child: _imageFile != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              _imageFile!,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: CircleAvatar(
                              backgroundColor:
                                  Colors.black.withValues(alpha: 0.6),
                              radius: 16,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.close,
                                  size: 18,
                                  color: Colors.white,
                                ),
                                onPressed: () =>
                                    setState(() => _imageFile = null),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          const Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 36,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _vTxt(
                              context,
                              en: 'Tap to select flyer image',
                              si: 'පින්තූරයක් තෝරන්න තට්ටු කරන්න',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Job Title*
            Text(
              '${_vTxt(context, en: 'Job Title', si: 'රැකියා නාමය')} *',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: _vTxt(
                  context,
                  en: 'e.g. Cashier, Shop Assistant, Delivery Helper',
                  si: 'උදා: කැෂියර්, සහයක, බෙදාහැරීම් සහයක',
                ),
                prefixIcon: const Icon(Icons.work_outline_rounded),
                filled: true,
                fillColor: theme.cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.3),
                  ),
                ),
              ),
              validator: (String? v) {
                if (v == null || v.trim().length < 3) {
                  return _vTxt(
                    context,
                    en: 'Title must be at least 3 characters',
                    si: 'නම අකුරු 3කට වඩා වැඩි විය යුතුය',
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Job Type*
            Text(
              '${_vTxt(context, en: 'Job Type', si: 'රැකියා වර්ගය')} *',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: JobConstants.jobTypes.map((String type) {
                final bool selected = _type == type;
                return ChoiceChip(
                  label: Text(type),
                  selected: selected,
                  onSelected: (bool s) {
                    if (s) {
                      setState(() => _type = type);
                    }
                  },
                  selectedColor: const Color(0xFF2563EB),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : theme.textTheme.bodyMedium?.color,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Workers Needed* (Labor Count)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${_vTxt(context, en: 'Workers Needed', si: 'අවශ්‍ය සේවක ගණන')} *',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _vTxt(
                            context,
                            en: 'Number of vacancies',
                            si: 'පුරප්පාඩු සංඛ්‍යාව',
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: <Widget>[
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: _laborCount > 1
                            ? () => setState(() => _laborCount--)
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          '$_laborCount',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF2563EB),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: _laborCount < 99
                            ? () => setState(() => _laborCount++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Description*
            Text(
              '${_vTxt(context, en: 'Description', si: 'විස්තරය')} *',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _description,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: _vTxt(
                  context,
                  en: 'Working hours, requirements, duties…',
                  si: 'වැඩ කරන වේලාව, වගකීම් සහ සුදුසුකම්…',
                ),
                filled: true,
                fillColor: theme.cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.3),
                  ),
                ),
              ),
              validator: (String? v) {
                if (v == null || v.trim().length < 5) {
                  return _vTxt(
                    context,
                    en: 'Please enter a description',
                    si: 'කරුණාකර විස්තරයක් ඇතුළත් කරන්න',
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Dates & Deadlines
            Text(
              _vTxt(
                context,
                en: 'Dates & Application Deadline',
                si: 'දිනයන් සහ අයදුම් කිරීමේ අවසන් දිනය',
              ),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                children: <Widget>[
                  ListTile(
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: Text(_vTxt(context, en: 'Start Date', si: 'ආරම්භක දිනය')),
                    subtitle: Text(
                      _startDate != null ? _formatDate(_startDate!) : '—',
                    ),
                    trailing: _startDate != null
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => setState(() => _startDate = null),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: () => _pickDate(
                      context: context,
                      initialDate: _startDate ?? DateTime.now(),
                      onSelected: (DateTime dt) =>
                          setState(() => _startDate = dt),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.event_busy_outlined),
                    title: Text(_vTxt(context, en: 'End Date', si: 'අවසන් දිනය')),
                    subtitle: Text(
                      _endDate != null ? _formatDate(_endDate!) : '—',
                    ),
                    trailing: _endDate != null
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => setState(() => _endDate = null),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: () => _pickDate(
                      context: context,
                      initialDate: _endDate ??
                          (_startDate ?? DateTime.now())
                              .add(const Duration(days: 30)),
                      onSelected: (DateTime dt) =>
                          setState(() => _endDate = dt),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.alarm_outlined),
                    title: Text(_vTxt(
                      context,
                      en: 'Apply Deadline',
                      si: 'අයදුම් කිරීමේ අවසාන වේලාව',
                    )),
                    subtitle: Text(
                      _applyDeadline != null
                          ? _formatDateTime(_applyDeadline!)
                          : '—',
                    ),
                    trailing: _applyDeadline != null
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () =>
                                setState(() => _applyDeadline = null),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: _pickDeadlineDateTime,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Salary & Location
            TextFormField(
              controller: _salary,
              decoration: InputDecoration(
                labelText: _vTxt(
                  context,
                  en: 'Salary / Pay (Optional)',
                  si: 'වැටුප (අවශ්‍ය නම්)',
                ),
                hintText: 'e.g. Rs. 2,000 / day, Negotiable',
                prefixIcon: const Icon(Icons.payments_outlined),
                filled: true,
                fillColor: theme.cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _location,
              decoration: InputDecoration(
                labelText: _vTxt(
                  context,
                  en: 'Location / City',
                  si: 'ස්ථානය / නගරය',
                ),
                prefixIcon: const Icon(Icons.location_on_outlined),
                filled: true,
                fillColor: theme.cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Contact Phone & WhatsApp
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: _vTxt(
                  context,
                  en: 'Contact Phone Number',
                  si: 'දුරකථන අංකය',
                ),
                prefixIcon: const Icon(Icons.phone_outlined),
                filled: true,
                fillColor: theme.cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _whatsapp,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: _vTxt(
                  context,
                  en: 'WhatsApp Number (Optional)',
                  si: 'WhatsApp අංකය (අවශ්‍ය නම්)',
                ),
                prefixIcon: const Icon(Icons.chat_outlined),
                filled: true,
                fillColor: theme.cardColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Submit Button
            FilledButton(
              onPressed: _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                backgroundColor: const Color(0xFF2563EB),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _vTxt(
                        context,
                        en: 'Submit Job for Approval',
                        si: 'රැකියාව අනුමැතිය සඳහා යොමු කරන්න',
                      ),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
