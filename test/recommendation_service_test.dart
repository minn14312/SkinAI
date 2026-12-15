
import 'package:flutter_test/flutter_test.dart';
import 'package:skinai_app/models/product.dart';
import 'package:skinai_app/services/recommendation_service.dart';

void main() {
  group('RecommendationService', () {
    final products = [
      const Product(
        id: 'P001',
        name: 'Oily Skin Cleanser',
        brand: 'Test Brand',
        category: 'Cleanser',
        priceRM: 25,
        sourceUrl: '',
        listedSkinType: 'Oily',
        listedConcerns: 'Acne and excess oil',
      ),
      const Product(
        id: 'P002',
        name: 'Dry Skin Moisturiser',
        brand: 'Test Brand',
        category: 'Moisturiser',
        priceRM: 45,
        sourceUrl: '',
        listedSkinType: 'Dry',
        listedConcerns: 'Dryness and hydration',
      ),
      const Product(
        id: 'P003',
        name: 'Universal Face Cream',
        brand: 'Test Brand',
        category: 'Moisturiser',
        priceRM: 80,
        sourceUrl: '',
        listedSkinType: 'For all skin types',
      ),
      const Product(
        id: 'P004',
        name: 'Body Lotion',
        brand: 'Test Brand',
        category: 'Other',
        priceRM: 20,
        sourceUrl: '',
        isFacialProduct: false,
      ),
    ];

    test('Excludes non-facial products', () {
      final results = RecommendationService.recommendProducts(
        products: products,
        answers: {},
      );

      expect(results.length, 3);
      expect(results.any((p) => p.id == 'P004'), false);
    });

    test('Filters by selected product category', () {
      final results = RecommendationService.recommendProducts(
        products: products,
        answers: {
          'productCategories': ['Cleanser'],
        },
      );

      expect(results.length, 1);
      expect(results.first.id, 'P001');
    });

    test('Filters by budget', () {
      final results = RecommendationService.recommendProducts(
        products: products,
        answers: {
          'budget': 'Below RM30',
        },
      );

      expect(results.length, 1);
      expect(results.first.id, 'P001');
    });

    test('Ranks matching skin type and concerns higher', () {
      final results = RecommendationService.recommendProducts(
        products: products,
        answers: {
          'skinType': 'Oily',
          'skinConcerns': ['Acne'],
        },
      );

      expect(results.first.id, 'P001');
      expect(results.first.recommendationScore, greaterThan(0));
    });

    test('Excludes products with unknown prices under selected budget', () {
      final unknownPriceProduct = const Product(
        id: 'P005',
        name: 'Unknown Price Cleanser',
        brand: 'Test Brand',
        category: 'Cleanser',
        sourceUrl: '',
        listedSkinType: 'Oily',
      );

      final results = RecommendationService.recommendProducts(
        products: [...products, unknownPriceProduct],
        answers: {
          'budget': 'Below RM30',
        },
      );

      expect(results.any((p) => p.id == 'P005'), false);
    });
  });
}
