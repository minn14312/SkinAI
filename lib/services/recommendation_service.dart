import '../models/product.dart';

class RecommendationService {
  /// Returns facial products ranked using questionnaire answers and, when
  /// confidence is at least 80%, the selected AI-predicted skin type.
  ///
  /// Scores are heuristic catalogue-match points, not probabilities
  /// or measurements of clinical effectiveness.
  static List<Product> recommendProducts({
    required List<Product> products,
    required Map<String, dynamic> answers,
    String? aiSkinType,
    double? aiConfidence,
  }) {
    final selectedCategories = _stringList(answers['productCategories']);
    final selectedConcerns = _stringList(answers['skinConcerns']);

    final budget = answers['budget']?.toString() ?? 'Not sure';
    final skinType = answers['skinType']?.toString() ?? 'Not sure';
    final sensitivity = answers['sensitivity']?.toString() ?? 'Not sure';
    final outdoorExposure =
        answers['outdoorExposure']?.toString() ?? 'Not sure';
    final sunscreenUse =
        answers['sunscreenOutdoorUse']?.toString() ?? 'Not sure';

    final routine = answers['skincareRoutine'] is Map
        ? Map<String, dynamic>.from(answers['skincareRoutine'] as Map)
        : <String, dynamic>{};

    final results = <Product>[];

    for (final product in products) {
      // Hard filter 1: facial products only.
      if (!product.isFacialProduct) continue;

      // Hard filter 2: selected product categories.
      if (selectedCategories.isNotEmpty &&
          !_matchesSelectedCategory(product, selectedCategories)) {
        continue;
      }

      // Hard filter 3: selected budget.
      if (!_matchesBudget(product, budget)) continue;

      final reasons = <String>[];
      var score = 0;

      // Selected category match: +5.
      if (selectedCategories.isNotEmpty &&
          _matchesSelectedCategory(product, selectedCategories)) {
        score += 5;
        reasons.add('Matches your selected product category');
      }

      // Listed skin type match: +4.
      final listedSkinType = product.listedSkinType.toLowerCase();
      final requestedSkinType = skinType.toLowerCase();

      if (skinType.toLowerCase() != 'not sure' &&
          listedSkinType.contains(requestedSkinType)) {
        score += 4;
        reasons.add('Listed for $skinType skin');
      } else if (_isAllSkinTypes(listedSkinType)) {
        score += 2;
        reasons.add('Listed for all skin types');
      }

      // AI face-scan skin-type bonus is applied only when confidence is >= 80%.
      // The AI result is a separate signal; it never overwrites questionnaire answers.
      final normalizedAiSkinType = aiSkinType?.trim() ?? '';
      final useAiScan =
          normalizedAiSkinType.isNotEmpty &&
          normalizedAiSkinType.toLowerCase() != 'not sure' &&
          (aiConfidence ?? 0) >= 80;

      if (useAiScan) {
        if (listedSkinType.contains(normalizedAiSkinType.toLowerCase())) {
          score += 2;
          reasons.add(
            'AI face scan: product listing includes '
            '$normalizedAiSkinType skin',
          );
        } else if (_isAllSkinTypes(listedSkinType)) {
          score += 1;
          reasons.add('AI face scan: product listing is for all skin types');
        }
      }

      // Selected skin concerns: +2 per matching concern.
      final productText = [
        product.name,
        product.listedConcerns,
        product.description,
      ].join(' ').toLowerCase();

      for (final concern in selectedConcerns) {
        if (concern.toLowerCase() == 'no particular concern') continue;

        if (_matchesConcern(productText, concern)) {
          score += 2;
          reasons.add('Product listing mentions $concern');
        }
      }

      // Sensitivity wording: +2 for Often or Sometimes.
      if (sensitivity == 'Often' || sensitivity == 'Sometimes') {
        if (_mentionsSensitiveSkin(productText)) {
          score += 2;
          reasons.add('Listing mentions sensitive skin');
        }
      }

      // Existing routine: +2 if the user does not use a selected category.
      for (final entry in routine.entries) {
        final category = entry.key.toString();
        final answer = entry.value.toString();

        if (answer == 'No' &&
            selectedCategories.any(
              (selected) => _sameCategory(selected, category),
            ) &&
            _productMatchesCategory(product, category)) {
          score += 2;
          reasons.add('May fill a gap in your $category routine');
          break;
        }
      }

      // Lifestyle bonuses apply only when sunscreen is selected.
      final sunscreenSelected = selectedCategories.any(
        (category) => _sameCategory(category, 'Sunscreen'),
      );

      if (sunscreenSelected && _productMatchesCategory(product, 'Sunscreen')) {
        if (outdoorExposure == 'Often') {
          score += 2;
          reasons.add('Relevant to frequent outdoor exposure');
        } else if (outdoorExposure == 'Sometimes') {
          score += 1;
          reasons.add('Relevant to occasional outdoor exposure');
        }

        if (sunscreenUse == 'Never' || sunscreenUse == 'Rarely') {
          score += 3;
          reasons.add('Supports your outdoor sunscreen routine');
        } else if (sunscreenUse == 'Sometimes') {
          score += 1;
          reasons.add('May support more consistent sunscreen use');
        }
      }

      results.add(
        product.copyWith(
          recommendationScore: score,
          recommendationReasons: reasons,
        ),
      );
    }

    // Sort by score, then price, then product name.
    results.sort((a, b) {
      final scoreComparison = b.recommendationScore.compareTo(
        a.recommendationScore,
      );

      if (scoreComparison != 0) return scoreComparison;

      if (a.priceRM != null && b.priceRM != null) {
        final priceComparison = a.priceRM!.compareTo(b.priceRM!);
        if (priceComparison != 0) return priceComparison;
      } else if (a.priceRM != null) {
        return -1;
      } else if (b.priceRM != null) {
        return 1;
      }

      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return results;
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return [];

    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static bool _matchesSelectedCategory(
    Product product,
    List<String> selectedCategories,
  ) {
    return selectedCategories.any(
      (selected) => _productMatchesCategory(product, selected),
    );
  }

  static bool _productMatchesCategory(Product product, String category) {
    final productCategories = [product.category, ...product.categories];

    return productCategories.any((item) => _sameCategory(item, category));
  }

  static bool _sameCategory(String first, String second) {
    String normalize(String value) {
      final text = value.toLowerCase().trim();

      if (text == 'face wash' || text == 'facial wash') {
        return 'cleanser';
      }
      if (text == 'moisturizer') return 'moisturiser';

      return text;
    }

    return normalize(first) == normalize(second);
  }

  static bool _matchesBudget(Product product, String budget) {
    if (budget == 'Not sure' || budget.isEmpty) return true;

    final price = product.priceRM;

    // Unknown prices cannot pass a selected numeric budget.
    if (price == null) return false;

    switch (budget) {
      case 'Below RM30':
        return price < 30;
      case 'RM30 - RM60':
        return price >= 30 && price <= 60;
      case 'RM61 - RM100':
        return price >= 61 && price <= 100;
      case 'Above RM100':
        return price > 100;
      default:
        return true;
    }
  }

  static bool _isAllSkinTypes(String value) {
    return value.contains('for all') ||
        value.contains('all skin types') ||
        value.trim() == 'all';
  }

  static bool _matchesConcern(String productText, String concern) {
    final normalizedConcern = concern.toLowerCase();

    final aliases = <String, List<String>>{
      'visible pores': ['visible pores', 'pores'],
      'uneven skin appearance': [
        'uneven skin',
        'uneven skin tone',
        'uneven appearance',
      ],
      'oiliness / shine': [
        'oiliness',
        'oily skin',
        'excess oil',
        'shine',
        'sebum',
      ],
      'dry-looking areas': ['dry-looking', 'dry skin', 'dryness', 'hydration'],
      'blackheads': ['blackheads', 'black head'],
      'redness': ['redness', 'red skin'],
      'pigmentation': ['pigmentation', 'dark spots', 'dark spot'],
      'acne': ['acne', 'pimple', 'blemish'],
    };

    final terms = aliases[normalizedConcern] ?? [normalizedConcern];

    return terms.any((term) => productText.contains(term));
  }

  static bool _mentionsSensitiveSkin(String text) {
    return text.contains('sensitive skin') ||
        text.contains('suitable for sensitive') ||
        text.contains('for sensitive skin');
  }
}
