import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/questionnaire_storage.dart';
import '../../services/scan_history_storage.dart';

class SkinProfileScreen extends StatefulWidget {
  final bool isActive;

  const SkinProfileScreen({super.key, required this.isActive});

  @override
  State<SkinProfileScreen> createState() => _SkinProfileScreenState();
}

class _SkinProfileScreenState extends State<SkinProfileScreen> {
  late Future<Map<String, dynamic>?> _profileFuture;
  late Future<List<ScanRecord>> _scanFuture;
  late Future<String?> _selectedScanKeyFuture;

  final ScanHistoryStorage _scanStorage = ScanHistoryStorage();

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  void _loadProfileData() {
    _profileFuture = QuestionnaireStorage.loadAnswers();
    _scanFuture = _scanStorage.getScans();
    _selectedScanKeyFuture = _scanStorage.getSelectedScanKey();
  }

  @override
  void didUpdateWidget(covariant SkinProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      _refreshProfile();
    }
  }

  void _refreshProfile() {
    setState(_loadProfileData);
  }

  String _formatValue(dynamic value) {
    if (value == null) return 'Not provided';

    if (value is List) {
      return value.isEmpty ? 'Not provided' : value.join(', ');
    }

    if (value is Map) {
      if (value.isEmpty) return 'Not provided';
      return value.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join('\n');
    }

    if (value is bool) return value ? 'Yes' : 'No';

    final formatted = value.toString().trim();
    return formatted.isEmpty ? 'Not provided' : formatted;
  }

  Widget _buildHeader(Map<String, dynamic> answers, List<ScanRecord> scans) {
    final skinType = _formatValue(answers['skinType']);
    final concernValue = answers['skinConcerns'];
    final concernCount = concernValue is List
        ? concernValue.length
        : (concernValue == null || concernValue.toString().isEmpty ? 0 : 1);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF7650B8), Color(0xFF9A7BD0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryPurple.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.white, size: 22),
              SizedBox(width: 8),
              Text(
                'YOUR SKINCARE OVERVIEW',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'My Skin Profile',
            style: TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'A summary of your skincare preferences and facial analysis.',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _headerStat(
                  icon: Icons.face_retouching_natural,
                  label: 'SKIN TYPE',
                  value: skinType,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _headerStat(
                  icon: Icons.fact_check_outlined,
                  label: 'SKIN CONCERNS',
                  value: '$concernCount recorded',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _headerStat(
                  icon: Icons.camera_alt_outlined,
                  label: 'TOTAL SCANS',
                  value: '${scans.length}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerStat({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 94),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppTheme.primaryPurple.withValues(alpha: 0.07)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.lavenderBackground,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppTheme.primaryPurple),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.darkText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _answerTile(String label, dynamic value, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 17, color: AppTheme.primaryPurple),
            const SizedBox(width: 9),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatValue(value),
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.darkText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFacialAnalysis(List<ScanRecord> scans, String? selectedScanKey) {
    if (scans.isEmpty) {
      return _sectionCard(
        title: 'Facial Skin Analysis',
        subtitle: 'Your saved AI facial scan results',
        icon: Icons.face_retouching_natural,
        children: const [
          Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Icon(
                    Icons.document_scanner_outlined,
                    size: 42,
                    color: AppTheme.softPurple,
                  ),
                  SizedBox(height: 9),
                  Text(
                    'No facial scans yet',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.darkText,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Complete a facial analysis to see your scan results here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    final latestScan = scans.first;
    final latestIsSelected =
        selectedScanKey != null &&
        _scanStorage.scanKey(latestScan) == selectedScanKey;

    return _sectionCard(
      title: 'Facial Skin Analysis',
      subtitle: 'Your latest saved AI facial scan',
      icon: Icons.face_retouching_natural,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.file(
                File(latestScan.imagePath),
                width: 104,
                height: 120,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 104,
                  height: 120,
                  color: AppTheme.lavenderBackground,
                  child: const Icon(
                    Icons.face,
                    size: 42,
                    color: AppTheme.primaryPurple,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${latestScan.skinType} skin',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.darkText,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${latestScan.confidence.toStringAsFixed(2)}% confidence',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryPurple,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _statusChip(
                    latestScan.confidence >= 80
                        ? 'Eligible for AI ranking'
                        : 'Questionnaire ranking only',
                    latestScan.confidence >= 80,
                  ),
                  if (latestIsSelected) ...[
                    const SizedBox(height: 7),
                    _statusChip('Selected for recommendations', true),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _answerTile(
          'Scan date',
          latestScan.scannedAt.toLocal().toString().split('.').first,
          icon: Icons.calendar_today_outlined,
        ),
        if (selectedScanKey != null && !latestIsSelected)
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Text(
              'A different scan is currently selected for recommendations. '
              'Manage your selection in Progress.',
              style: TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ),
      ],
    );
  }

  Widget _statusChip(String label, bool positive) {
    final color = positive ? Colors.teal.shade700 : Colors.deepOrange.shade700;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildRoutine(Map<String, dynamic> routine) {
    if (routine.isEmpty) {
      return const Text(
        'No skincare routine information provided.',
        style: TextStyle(fontSize: 12, color: Colors.black54),
      );
    }

    return Column(
      children: routine.entries.map((entry) {
        final value = entry.value;
        final isUsing =
            value == true ||
            (value is String &&
                value.toLowerCase() != 'no' &&
                value.toLowerCase() != 'false' &&
                value.isNotEmpty);

        return Container(
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.lavenderBackground.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            children: [
              Icon(
                isUsing ? Icons.check_circle_outline : Icons.circle_outlined,
                color: isUsing ? Colors.teal.shade700 : Colors.black38,
                size: 19,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  entry.key,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.darkText,
                  ),
                ),
              ),
              Text(
                _formatValue(value),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isUsing ? Colors.teal.shade700 : Colors.black54,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildProfile(
    Map<String, dynamic> answers,
    List<ScanRecord> scans,
    String? selectedScanKey,
  ) {
    final routine = answers['skincareRoutine'] is Map
        ? Map<String, dynamic>.from(answers['skincareRoutine'])
        : <String, dynamic>{};

    return RefreshIndicator(
      onRefresh: () async => _refreshProfile(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _buildHeader(answers, scans),
          const SizedBox(height: 18),
          _sectionCard(
            title: 'Skin Information',
            subtitle: 'Your questionnaire-based skin profile',
            icon: Icons.face_outlined,
            children: [
              _answerTile('Skin type', answers['skinType']),
              _answerTile('Skin concerns', answers['skinConcerns']),
              _answerTile('Sensitivity', answers['sensitivity']),
            ],
          ),
          _sectionCard(
            title: 'Current Skincare Routine',
            subtitle: 'Products and steps you currently use',
            icon: Icons.water_drop_outlined,
            children: [_buildRoutine(routine)],
          ),
          _sectionCard(
            title: 'Product Preferences',
            subtitle: 'Your preferred product options',
            icon: Icons.shopping_bag_outlined,
            children: [
              _answerTile('Preferred categories', answers['productCategories']),
              _answerTile('Budget per product', answers['budget']),
            ],
          ),
          _sectionCard(
            title: 'Lifestyle and Habits',
            subtitle: 'Daily habits that may affect your skincare',
            icon: Icons.wb_sunny_outlined,
            children: [
              _answerTile('Outdoor exposure', answers['outdoorExposure']),
              _answerTile('Sunscreen usage', answers['sunscreenOutdoorUse']),
            ],
          ),
          _buildFacialAnalysis(scans, selectedScanKey),
          if (answers['savedAt'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Center(
                child: Text(
                  'Questionnaire last updated: ${answers['savedAt']}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10, color: Colors.black45),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNoProfile() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: const BoxDecoration(
                color: AppTheme.lavenderBackground,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.assignment_outlined,
                size: 40,
                color: AppTheme.primaryPurple,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'No Skin Profile Yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Complete your skin questionnaire to create your personalised profile.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lavenderBackground,
      appBar: AppBar(
        title: const Text('My Skin Profile'),
        actions: [
          IconButton(
            onPressed: _refreshProfile,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh profile',
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _profileFuture,
        builder: (context, profileSnapshot) {
          if (profileSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (profileSnapshot.hasError) {
            return const Center(
              child: Text('Unable to load your skin profile.'),
            );
          }

          final answers = profileSnapshot.data;
          if (answers == null) return _buildNoProfile();

          return FutureBuilder<List<ScanRecord>>(
            future: _scanFuture,
            builder: (context, scanSnapshot) {
              if (scanSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (scanSnapshot.hasError) {
                return const Center(
                  child: Text('Unable to load facial scan results.'),
                );
              }

              return FutureBuilder<String?>(
                future: _selectedScanKeyFuture,
                builder: (context, selectedSnapshot) {
                  if (selectedSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (selectedSnapshot.hasError) {
                    return const Center(
                      child: Text('Unable to load selected scan information.'),
                    );
                  }

                  return _buildProfile(
                    answers,
                    scanSnapshot.data ?? [],
                    selectedSnapshot.data,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
