import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/product.dart';
import '../../services/product_data_service.dart';
import '../../services/questionnaire_storage.dart';
import '../../services/scan_history_storage.dart';
import '../../services/recommendation_service.dart';

class DiscoverScreen extends StatefulWidget {
  final VoidCallback onQuestionnaireTap;

  const DiscoverScreen({super.key, required this.onQuestionnaireTap});

  @override
  State<DiscoverScreen> createState() => DiscoverScreenState();
}

class DiscoverScreenState extends State<DiscoverScreen> {
  Future<_DiscoverData>? _dataFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    _dataFuture = _fetchData();
  }

  Future<void> refresh() async {
    setState(_loadData);
    await _dataFuture;
  }

  Future<_DiscoverData> _fetchData() async {
    final products = await ProductDataService().loadProducts();
    final answers = await QuestionnaireStorage.loadAnswers();

    final scanStorage = ScanHistoryStorage();
    final scans = await scanStorage.getScans();
    final selectedKey = await scanStorage.getSelectedScanKey();

    ScanRecord? selectedScan;
    if (selectedKey != null) {
      for (final scan in scans) {
        if (scanStorage.scanKey(scan) == selectedKey) {
          selectedScan = scan;
          break;
        }
      }

      // If the selected scan no longer exists, clear the stale selection.
      // Do not silently choose the newest scan.
      if (selectedScan == null) {
        await scanStorage.clearSelectedScan();
      }
    }

    if (answers == null) {
      return _DiscoverData(
        products: products,
        recommendations: [],
        hasQuestionnaire: false,
        selectedScan: selectedScan,
      );
    }

    final recommendations = RecommendationService.recommendProducts(
      products: products,
      answers: answers,
      aiSkinType: selectedScan?.skinType,
      aiConfidence: selectedScan?.confidence,
    );

    return _DiscoverData(
      products: products,
      recommendations: recommendations,
      hasQuestionnaire: true,
      selectedScan: selectedScan,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Discover Skincare',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: FutureBuilder<_DiscoverData>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _ErrorView(
              message: snapshot.error.toString(),
              onRetry: refresh,
            );
          }

          final data = snapshot.data;

          if (data == null) {
            return const Center(
              child: Text('Unable to load skincare products.'),
            );
          }

          if (!data.hasQuestionnaire) {
            return _QuestionnairePrompt(
              onQuestionnaireTap: widget.onQuestionnaireTap,
            );
          }

          if (data.recommendations.isEmpty) {
            return _EmptyRecommendations(
              onQuestionnaireTap: widget.onQuestionnaireTap,
            );
          }

          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSelectedScanSummary(data.selectedScan),
                const SizedBox(height: 16),
                _buildIntroduction(
                  data.recommendations.length,
                  data.selectedScan,
                ),
                const SizedBox(height: 18),
                ...data.recommendations.map(
                  (product) => _ProductCard(product: product),
                ),
                const SizedBox(height: 20),
                const _Disclaimer(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSelectedScanSummary(ScanRecord? selectedScan) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.lavenderBackground),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.face_retouching_natural,
                color: AppTheme.primaryPurple,
              ),
              SizedBox(width: 8),
              Text(
                'Facial scan selected in Progress',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.darkText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Manage your recommendation scan from the Progress tab.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          if (selectedScan == null)
            const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.black45, size: 19),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No scan selected. Recommendations use your questionnaire only.',
                    style: TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Image.file(
                    File(selectedScan.imagePath),
                    width: 58,
                    height: 58,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 58,
                      height: 58,
                      color: AppTheme.lavenderBackground,
                      child: const Icon(
                        Icons.face,
                        color: AppTheme.primaryPurple,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${selectedScan.skinType} skin',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.darkText,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${selectedScan.confidence.toStringAsFixed(2)}% confidence',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        selectedScan.confidence >= 80
                            ? 'Eligible for AI recommendation ranking'
                            : 'Below 80% threshold — questionnaire ranking only',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: selectedScan.confidence >= 80
                              ? Colors.teal.shade700
                              : Colors.deepOrange.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildIntroduction(int count, ScanRecord? selectedScan) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.lavenderBackground,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.auto_awesome,
            color: AppTheme.primaryPurple,
            size: 30,
          ),
          const SizedBox(height: 10),
          const Text(
            'Your skincare matches',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: AppTheme.darkText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            selectedScan != null && selectedScan.confidence >= 80
                ? '$count products ranked using your questionnaire and selected AI face scan.'
                : '$count products ranked using your questionnaire preferences.',
            style: const TextStyle(color: Colors.black54, fontSize: 14),
          ),
          if (selectedScan != null) ...[
            const SizedBox(height: 10),
            Text(
              selectedScan.confidence >= 80
                  ? 'Selected AI scan: ${selectedScan.skinType} skin '
                        '(${selectedScan.confidence.toStringAsFixed(2)}% confidence)'
                  : 'Selected AI scan: ${selectedScan.skinType} skin '
                        '(${selectedScan.confidence.toStringAsFixed(2)}% confidence). '
                        'Scan confidence is below the 80% recommendation threshold, '
                        'so it was not used for product ranking.',
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _DiscoverData {
  final List<Product> products;
  final List<Product> recommendations;
  final bool hasQuestionnaire;
  final ScanRecord? selectedScan;

  const _DiscoverData({
    required this.products,
    required this.recommendations,
    required this.hasQuestionnaire,
    required this.selectedScan,
  });
}

class _ProductCard extends StatelessWidget {
  final Product product;

  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: AppTheme.lavenderBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.spa_outlined,
                    color: AppTheme.primaryPurple,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.brand,
                        style: const TextStyle(
                          color: AppTheme.primaryPurple,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppTheme.darkText,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        product.category,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (product.recommendationReasons.isNotEmpty) ...[
              const SizedBox(height: 12),
              _RecommendationSourceLabels(
                reasons: product.recommendationReasons,
              ),
            ],
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Catalogue match score',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
                Text(
                  '${product.recommendationScore} points',
                  style: const TextStyle(
                    color: AppTheme.primaryPurple,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              product.priceRM != null
                  ? 'RM ${product.priceRM!.toStringAsFixed(2)}'
                  : 'Price unavailable',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 19,
                color: AppTheme.darkText,
              ),
            ),
            if (product.productSize.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                product.productSize,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
            if (product.recommendationReasons.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Why this product matched',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...product.recommendationReasons.map(
                (reason) => Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 17,
                        color: AppTheme.primaryPurple,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          reason,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (product.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                product.description,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
            ],
            if (product.ingredients.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  'Ingredients (${product.ingredients.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                children: product.ingredients.map((ingredient) {
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      ingredient.name,
                      style: const TextStyle(fontSize: 13),
                    ),
                    subtitle: Text(
                      ingredient.functions.isEmpty
                          ? 'Function not available'
                          : ingredient.functions,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: ingredient.requiresManualReview
                        ? const Icon(
                            Icons.info_outline,
                            color: Colors.orange,
                            size: 19,
                          )
                        : null,
                  );
                }).toList(),
              ),
            if (product.warnings.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Product warnings: ${product.warnings}',
                style: const TextStyle(color: Colors.deepOrange, fontSize: 12),
              ),
            ],
            if (product.sourceUrl.isNotEmpty) ...[
              const SizedBox(height: 12),
              SelectableText(
                'Watsons source: ${product.sourceUrl}',
                style: const TextStyle(
                  color: AppTheme.primaryPurple,
                  fontSize: 11,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RecommendationSourceLabels extends StatelessWidget {
  final List<String> reasons;

  const _RecommendationSourceLabels({required this.reasons});

  @override
  Widget build(BuildContext context) {
    final hasAiMatch = reasons.any(
      (reason) => reason.startsWith('AI face scan:'),
    );
    final hasQuestionnaireMatch = reasons.any(
      (reason) => !reason.startsWith('AI face scan:'),
    );

    final labels = <Widget>[];
    if (hasQuestionnaireMatch) {
      labels.add(
        _sourceChip(
          'Questionnaire match',
          AppTheme.primaryPurple,
          Icons.assignment_outlined,
        ),
      );
    }
    if (hasAiMatch) {
      labels.add(
        _sourceChip(
          'AI face scan match',
          Colors.teal.shade700,
          Icons.face_retouching_natural,
        ),
      );
    }
    if (hasQuestionnaireMatch && hasAiMatch) {
      labels.add(
        _sourceChip(
          'Questionnaire + AI',
          Colors.indigo.shade700,
          Icons.auto_awesome,
        ),
      );
    }

    return Wrap(spacing: 6, runSpacing: 6, children: labels);
  }

  Widget _sourceChip(String label, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionnairePrompt extends StatelessWidget {
  final VoidCallback onQuestionnaireTap;

  const _QuestionnairePrompt({required this.onQuestionnaireTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.assignment_outlined,
              size: 65,
              color: AppTheme.primaryPurple,
            ),
            const SizedBox(height: 18),
            const Text(
              'Let’s understand your skin',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              'Complete your skincare questionnaire to discover '
              'products that match your preferences.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: onQuestionnaireTap,
              child: const Text('Complete Questionnaire'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyRecommendations extends StatelessWidget {
  final VoidCallback onQuestionnaireTap;

  const _EmptyRecommendations({required this.onQuestionnaireTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.search_off,
              size: 60,
              color: AppTheme.primaryPurple,
            ),
            const SizedBox(height: 16),
            const Text(
              'No matching products found',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
            const SizedBox(height: 8),
            const Text(
              'Try reviewing your selected categories or budget.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: onQuestionnaireTap,
              child: const Text('Review Questionnaire'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 50, color: Colors.red),
            const SizedBox(height: 12),
            const Text(
              'Unable to load recommendations',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Try Again')),
          ],
        ),
      ),
    );
  }
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        'Disclaimer: Recommendations are based on product catalogue '
        'information and your questionnaire preferences. They are not '
        'medical advice, a diagnosis, or a guarantee of product effectiveness. '
        'Prices reflect the collected catalogue snapshot and may change.',
        style: TextStyle(fontSize: 11, color: Colors.black54),
      ),
    );
  }
}
