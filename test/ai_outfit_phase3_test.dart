import 'package:flutter_test/flutter_test.dart';
import 'package:tessera/services/api_exception.dart';
import 'package:tessera/tarz/data/outfit_mapper.dart';
import 'package:tessera/tarz/models/tarz_outfit.dart';
import 'package:tessera/tarz/models/tarz_product_preview.dart';

void main() {
  group('TarzAiUsage Model Tests', () {
    test('parses weekly ai-usage response correctly', () {
      final json = {
        'enabled': true,
        'limitType': 'weekly',
        'limitCount': 3,
        'usedCount': 1,
        'remaining': 2,
      };

      final usage = TarzAiUsage.fromJson(json);

      expect(usage.enabled, isTrue);
      expect(usage.limitType, 'weekly');
      expect(usage.limitCount, 3);
      expect(usage.usedCount, 1);
      expect(usage.remaining, 2);
      expect(usage.isWeekly, isTrue);
      expect(usage.isDaily, isFalse);
      expect(usage.limitTypeLabelAz, 'Həftəlik limit');
    });

    test('parses daily ai-usage response correctly', () {
      final json = {
        'enabled': false,
        'limitType': 'daily',
        'limitCount': 5,
        'usedCount': 5,
        'remaining': 0,
      };

      final usage = TarzAiUsage.fromJson(json);

      expect(usage.enabled, isFalse);
      expect(usage.limitType, 'daily');
      expect(usage.limitCount, 5);
      expect(usage.usedCount, 5);
      expect(usage.remaining, 0);
      expect(usage.isWeekly, isFalse);
      expect(usage.isDaily, isTrue);
      expect(usage.limitTypeLabelAz, 'Günlük limit');
    });

    test('copyWith updates fields as expected', () {
      final original = TarzAiUsage(
        enabled: true,
        limitType: 'weekly',
        limitCount: 3,
        usedCount: 1,
        remaining: 2,
      );

      final updated = original.copyWith(remaining: 1, usedCount: 2);

      expect(updated.remaining, 1);
      expect(updated.usedCount, 2);
      expect(updated.limitCount, 3);
      expect(updated.enabled, isTrue);
    });
  });

  group('TarzSavedOutfit AI Image Merging & State Tests', () {
    final baseOutfit = TarzSavedOutfit(
      id: '662fa9c84e1b8a0012e84123',
      name: 'Bahar kombini',
      items: const [
        TarzOutfitItem(
          role: 'top',
          product: TarzProductPreview(
            id: '69a7390902527190857b0201',
            title: 'Kətan Köynək',
            priceLabel: '69.90 ₼',
            imageUrl: 'https://example.com/top.jpg',
          ),
        ),
        TarzOutfitItem(
          role: 'bottom',
          product: TarzProductPreview(
            id: '69a7390902527190857b0202',
            title: 'Cins Şalvar',
            priceLabel: '89.90 ₼',
            imageUrl: 'https://example.com/bottom.jpg',
          ),
        ),
        TarzOutfitItem(
          role: 'shoes',
          product: TarzProductPreview(
            id: '69a7390902527190857b0203',
            title: 'Ağ Ked',
            priceLabel: '119.90 ₼',
            imageUrl: 'https://example.com/shoes.jpg',
          ),
        ),
      ],
      createdAt: DateTime.parse('2026-10-27T10:00:00.000Z'),
    );

    test('validProductsWithImagesCount counts valid images', () {
      expect(baseOutfit.validProductsWithImagesCount, 3);

      final incompleteOutfit = TarzSavedOutfit(
        id: '662fa9c84e1b8a0012e84123',
        items: const [
          TarzOutfitItem(
            role: 'top',
            product: TarzProductPreview(
              id: '69a7390902527190857b0201',
              title: 'Köynək',
              priceLabel: '50 ₼',
              imageUrl: '', // empty image
            ),
          ),
          TarzOutfitItem(
            role: 'bottom',
            product: TarzProductPreview(
              id: '69a7390902527190857b0202',
              title: 'Şalvar',
              priceLabel: '50 ₼',
              imageUrl: 'https://example.com/b.jpg',
            ),
          ),
        ],
      );

      expect(incompleteOutfit.validProductsWithImagesCount, 1);
    });

    test('merges partial AI response without losing items', () {
      final aiResponseData = {
        '_id': '662fa9c84e1b8a0012e84123',
        'aiImageUrl': 'https://v3b.fal.media/files/example.jpg',
        'aiImageStatus': 'completed',
        'aiGeneratedAt': '2026-10-27T18:45:00.000Z',
        'aiProvider': 'fal.ai',
        'aiModel': 'fal-ai/flux-pro/v1.1',
      };

      final merged = baseOutfit.copyWith(
        aiImageUrl: aiResponseData['aiImageUrl']?.toString(),
        aiImageStatus: aiResponseData['aiImageStatus']?.toString(),
        aiGeneratedAt:
            DateTime.tryParse(aiResponseData['aiGeneratedAt']?.toString() ?? ''),
        aiProvider: aiResponseData['aiProvider']?.toString(),
        aiModel: aiResponseData['aiModel']?.toString(),
      );

      expect(merged.id, '662fa9c84e1b8a0012e84123');
      expect(merged.name, 'Bahar kombini');
      expect(merged.items.length, 3);
      expect(merged.items[0].product.title, 'Kətan Köynək');
      expect(merged.hasAiImage, isTrue);
      expect(merged.isCompleted, isTrue);
      expect(merged.isGenerating, isFalse);
      expect(merged.isFailed, isFalse);
      expect(merged.aiImageUrl, 'https://v3b.fal.media/files/example.jpg');
      expect(merged.aiProvider, 'fal.ai');
      expect(merged.aiModel, 'fal-ai/flux-pro/v1.1');
    });

    test('OutfitMapper.savedFromJson parses aiGeneratedAt', () {
      final json = {
        '_id': '662fa9c84e1b8a0012e84123',
        'name': 'Test kombin',
        'items': [
          {
            'role': 'top',
            'product': {
              '_id': '69a7390902527190857b0201',
              'name': 'Köynək',
              'price': 69.90,
              'images': ['https://example.com/top.jpg'],
            },
          },
        ],
        'aiImageUrl': 'https://example.com/ai.jpg',
        'aiImageStatus': 'completed',
        'aiGeneratedAt': '2026-10-27T18:45:00.000Z',
        'aiModel': 'fal-ai/flux-pro/v1.1',
        'aiProvider': 'fal.ai',
      };

      final parsed = OutfitMapper.savedFromJson(json);

      expect(parsed, isNotNull);
      expect(parsed!.id, '662fa9c84e1b8a0012e84123');
      expect(parsed.aiImageUrl, 'https://example.com/ai.jpg');
      expect(parsed.aiImageStatus, 'completed');
      expect(
        parsed.aiGeneratedAt,
        DateTime.parse('2026-10-27T18:45:00.000Z'),
      );
    });

    test('ApiException holds data and status code', () {
      const e = ApiException(
        'AI generasiya limitiniz bitib.',
        statusCode: 429,
        data: {'remaining': 0, 'limitCount': 3},
      );

      expect(e.statusCode, 429);
      expect(e.message, 'AI generasiya limitiniz bitib.');
      expect(e.data?['remaining'], 0);
      expect(e.data?['limitCount'], 3);
    });
  });
}

