import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../services/scan_history_storage.dart';

class ScanHistoryScreen extends StatefulWidget {
  final bool isActive;

  const ScanHistoryScreen({super.key, required this.isActive});

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  final ScanHistoryStorage _storage = ScanHistoryStorage();

  List<ScanRecord> _scans = [];
  String? _selectedScanKey;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadScans();
  }

  @override
  void didUpdateWidget(covariant ScanHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      _loadScans();
    }
  }

  Future<void> _loadScans() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final scans = await _storage.getScans();
      final selectedKey = await _storage.getSelectedScanKey();
      if (!mounted) return;
      setState(() {
        _scans = scans;
        _selectedScanKey = selectedKey;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _selectScan(ScanRecord record) async {
    try {
      await _storage.setSelectedScan(record);
      if (!mounted) return;
      setState(() {
        _selectedScanKey = _storage.scanKey(record);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Scan selected for product recommendations.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to select scan: $error')));
    }
  }

  Future<void> _deleteScan(ScanRecord record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete scan?'),
        content: const Text(
          'This scan will be removed from your history and its saved image will be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _storage.deleteScan(record);
      final imageFile = File(record.imagePath);
      if (await imageFile.exists()) {
        await imageFile.delete();
      }
      await _loadScans();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Scan deleted.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to delete scan: $error')));
    }
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year · $hour:$minute';
  }

  Color _skinTypeColor(String skinType) {
    switch (skinType.toLowerCase()) {
      case 'dry':
        return Colors.orange.shade700;
      case 'oily':
        return Colors.blue.shade700;
      case 'normal':
        return Colors.green.shade700;
      case 'combination':
        return AppTheme.primaryPurple;
      default:
        return AppTheme.darkText;
    }
  }

  Widget _buildScanCard(ScanRecord record) {
    final imageFile = File(record.imagePath);
    final isSelected = _selectedScanKey == _storage.scanKey(record);
    final isAiEligible = record.confidence >= 80;

    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: SizedBox(
                    width: 88,
                    height: 104,
                    child: imageFile.existsSync()
                        ? Image.file(imageFile, fit: BoxFit.cover)
                        : Container(
                            color: AppTheme.lavenderBackground,
                            child: const Icon(
                              Icons.image_not_supported_outlined,
                              color: AppTheme.primaryPurple,
                              size: 30,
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
                        '${record.skinType} Skin',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: _skinTypeColor(record.skinType),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'Confidence: ${record.confidence.toStringAsFixed(2)}%',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        _formatDate(record.scannedAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (isSelected)
                            const Chip(
                              avatar: Icon(Icons.check_circle, size: 16),
                              label: Text('Selected'),
                              visualDensity: VisualDensity.compact,
                            ),
                          Chip(
                            label: Text(
                              isAiEligible
                                  ? 'Eligible for AI ranking'
                                  : 'Questionnaire ranking only',
                            ),
                            backgroundColor: isAiEligible
                                ? Colors.green.withValues(alpha: 0.10)
                                : Colors.orange.withValues(alpha: 0.10),
                            labelStyle: TextStyle(
                              fontSize: 10,
                              color: isAiEligible
                                  ? Colors.green.shade800
                                  : Colors.orange.shade900,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Delete scan',
                  onPressed: () => _deleteScan(record),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: isSelected
                  ? OutlinedButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text(
                        'Selected for recommendations',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        disabledForegroundColor: AppTheme.primaryPurple,
                        side: BorderSide(
                          color: AppTheme.primaryPurple.withValues(alpha: 0.35),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  : OutlinedButton.icon(
                      onPressed: () => _selectScan(record),
                      icon: const Icon(Icons.auto_awesome, size: 18),
                      label: const Text(
                        'Use for recommendations',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryPurple,
                        side: BorderSide(
                          color: AppTheme.primaryPurple.withValues(alpha: 0.55),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryPurple),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 42,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadScans,
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_scans.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history,
                size: 66,
                color: AppTheme.primaryPurple.withValues(alpha: 0.65),
              ),
              const SizedBox(height: 16),
              const Text(
                'No Scan History Yet',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your completed skin analysis scans will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, height: 1.5),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadScans,
      color: AppTheme.primaryPurple,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome,
                  color: AppTheme.primaryPurple,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recommendation scan',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _selectedScanKey == null
                            ? 'No scan selected. Questionnaire preferences will be used.'
                            : 'Your selected scan will be used in Discover.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_selectedScanKey != null)
                  IconButton(
                    tooltip: 'Clear selected scan',
                    onPressed: () async {
                      await _storage.clearSelectedScan();
                      if (!mounted) return;
                      setState(() => _selectedScanKey = null);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Selected scan cleared. Questionnaire-only recommendations will be used.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
          ),
          Text(
            '${_scans.length} saved ${_scans.length == 1 ? 'scan' : 'scans'}',
            style: const TextStyle(color: Colors.black54, fontSize: 13),
          ),
          const SizedBox(height: 12),
          ..._scans.map(_buildScanCard),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lavenderBackground,
      appBar: AppBar(
        title: const Text(
          'Scan History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh history',
            onPressed: _loadScans,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
}
