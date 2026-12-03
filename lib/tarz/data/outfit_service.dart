import '../../services/api_client.dart';
import '../../services/api_exception.dart';
import '../../services/auth_storage.dart';
import '../data/outfit_mapper.dart';
import '../data/product_mapper.dart';
import '../models/tarz_outfit.dart';
import '../models/tarz_product_preview.dart';

class GenerateAiImageResult {
  const GenerateAiImageResult({
    required this.outfit,
    this.remaining,
    this.limitCount,
  });

  final TarzSavedOutfit outfit;
  final int? remaining;
  final int? limitCount;
}

/// Outfits API — `GET /outfits/me`, `POST /outfits`, `GET /outfits/ai-usage`, `POST /outfits/:id/generate-ai-image`.
class OutfitService {
  OutfitService({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  static bool _isMongoId(String? value) {
    if (value == null) return false;
    return RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(value.trim());
  }

  /// `GET /outfits/ai-usage` — istifadəçinin qalan AI hüququ və limitləri.
  Future<TarzAiUsage?> fetchAiUsage() async {
    final token = await AuthStorage.instance.getToken();
    if (token == null || token.isEmpty) return null;

    final body = await _client.get('/outfits/ai-usage', bearerToken: token);
    final raw = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : (body is Map<String, dynamic> ? body : null);
    if (raw == null) {
      throw const ApiException('Serverdən etibarsız AI istifadə məlumatı alındı');
    }
    return TarzAiUsage.fromJson(raw);
  }

  /// `POST /outfits/:outfitId/generate-ai-image` — AI obraz yarat.
  Future<GenerateAiImageResult> generateAiImage(TarzSavedOutfit outfit) async {
    final token = await AuthStorage.instance.getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException('AI obraz yaratmaq üçün daxil olun', statusCode: 401);
    }

    final outfitId = outfit.id.trim();
    if (!_isMongoId(outfitId)) {
      throw const ApiException('Etibarsız kombin ID-si');
    }

    // Client-side validation: ən azı 3 şəkilli məhsul
    if (outfit.validProductsWithImagesCount < 3) {
      throw const ApiException(
        'Kombin üçün ən azı 3 şəkilli məhsul tələb olunur.',
        statusCode: 400,
      );
    }

    final ApiPostResult result;
    try {
      result = await _client.post(
        '/outfits/$outfitId/generate-ai-image',
        body: const {},
        bearerToken: token,
        timeout: const Duration(seconds: 60),
      );
    } on ApiException catch (e) {
      if (e.statusCode == 400) {
        throw ApiException(
          'Kombin üçün ən azı 3 şəkilli məhsul tələb olunur.',
          statusCode: 400,
          data: e.data,
        );
      }
      if (e.statusCode == 403) {
        throw ApiException(
          'AI Obraz Generator hazırda aktiv deyil.',
          statusCode: 403,
          data: e.data,
        );
      }
      if (e.statusCode == 429) {
        final message = (e.message.isNotEmpty && !e.message.contains('429'))
            ? e.message
            : 'AI generasiya limitiniz bitib.';
        throw ApiException(message, statusCode: 429, data: e.data);
      }
      rethrow;
    }

    final data = result.data['outfit'] ??
        (result.data['data'] is Map ? (result.data['data']['outfit'] ?? result.data['data']) : null) ??
        result.data;

    if (data is! Map<String, dynamic>) {
      throw const ApiException('Serverdən etibarsız AI obraz cavabı alındı');
    }

    // Merge returned fields into existing outfit (do NOT overwrite existing items/products)
    final updatedOutfit = outfit.copyWith(
      id: data['_id']?.toString() ?? outfit.id,
      aiImageUrl: data['aiImageUrl']?.toString() ?? outfit.aiImageUrl,
      aiImageStatus: data['aiImageStatus']?.toString() ?? 'completed',
      aiGeneratedAt: DateTime.tryParse(data['aiGeneratedAt']?.toString() ?? '') ??
          outfit.aiGeneratedAt ??
          DateTime.now(),
      aiProvider: data['aiProvider']?.toString() ?? outfit.aiProvider,
      aiModel: data['aiModel']?.toString() ?? outfit.aiModel,
    );

    final remaining = (result.data['remaining'] as num?)?.toInt() ??
        (result.data['data'] is Map ? (result.data['data']['remaining'] as num?)?.toInt() : null);
    final limitCount = (result.data['limitCount'] as num?)?.toInt() ??
        (result.data['data'] is Map ? (result.data['data']['limitCount'] as num?)?.toInt() : null);

    return GenerateAiImageResult(
      outfit: updatedOutfit,
      remaining: remaining,
      limitCount: limitCount,
    );
  }

  Future<List<TarzSavedOutfit>> fetchMyOutfits() async {
    final token = await AuthStorage.instance.getToken();
    if (token == null || token.isEmpty) return const [];

    try {
      final body = await _client.get('/outfits/me', bearerToken: token);
      final list = OutfitMapper.savedListFromResponse(body);
      // Backend çox vaxt yalnız productId qaytarır — şəkil/ad üçün hydrate.
      return Future.wait(list.map(_hydrateOutfit));
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) return const [];
      rethrow;
    }
  }

  Future<TarzSavedOutfit?> saveOutfit(
    TarzGeneratedOutfit outfit, {
    String? name,
  }) async {
    final token = await AuthStorage.instance.getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException('Kombin saxlamaq üçün daxil olun');
    }

    final localItems = outfit.displayItems;
    if (localItems.isEmpty) {
      throw const ApiException('Saxlanılacaq kombin yoxdur');
    }

    final result = await _client.post(
      '/outfits',
      body: OutfitMapper.toSaveBody(outfit, name: name),
      bearerToken: token,
    );

    final data = result.data['data'] ?? result.data['outfit'] ?? result.data;
    if (data is Map<String, dynamic>) {
      final parsed = OutfitMapper.savedFromJson(data);
      final id = parsed?.id ??
          data['_id']?.toString() ??
          DateTime.now().millisecondsSinceEpoch.toString();

      // API populate etməyibsə lokal şəkilli snapshot saxla.
      final remoteItems = parsed?.items ?? const <TarzOutfitItem>[];
      final hasImages = remoteItems.any(
        (e) => (e.product.imageUrl ?? '').isNotEmpty,
      );

      return TarzSavedOutfit(
        id: id,
        name: parsed?.name ?? name ?? outfit.suggestedName,
        items: hasImages ? remoteItems : localItems,
        createdAt: parsed?.createdAt ?? DateTime.now(),
        aiImageUrl: parsed?.aiImageUrl,
        aiImageStatus: parsed?.aiImageStatus,
        aiGeneratedAt: parsed?.aiGeneratedAt,
        aiModel: parsed?.aiModel,
        aiProvider: parsed?.aiProvider,
      );
    }

    return TarzSavedOutfit(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name ?? outfit.suggestedName,
      items: localItems,
      createdAt: DateTime.now(),
    );
  }

  Future<void> deleteOutfit(String outfitId) async {
    final token = await AuthStorage.instance.getToken();
    if (token == null || token.isEmpty) {
      throw const ApiException('Kombin silmək üçün daxil olun');
    }

    await _client.delete('/outfits/$outfitId', bearerToken: token);
  }

  Future<TarzSavedOutfit> _hydrateOutfit(TarzSavedOutfit outfit) async {
    if (outfit.items.isEmpty) return outfit;

    final needsHydration = outfit.items.any(_needsProductHydration);
    if (!needsHydration) return outfit;

    final hydrated = await Future.wait(
      outfit.items.map((item) async {
        if (!_needsProductHydration(item)) return item;
        final product = await _fetchProductPreview(item.product.id);
        if (product == null) return item;
        return TarzOutfitItem(role: item.role, product: product);
      }),
    );

    return TarzSavedOutfit(
      id: outfit.id,
      name: outfit.name,
      items: hydrated,
      createdAt: outfit.createdAt,
      aiImageUrl: outfit.aiImageUrl,
      aiImageStatus: outfit.aiImageStatus,
      aiGeneratedAt: outfit.aiGeneratedAt,
      aiModel: outfit.aiModel,
      aiProvider: outfit.aiProvider,
    );
  }

  bool _needsProductHydration(TarzOutfitItem item) {
    final p = item.product;
    if (p.id.isEmpty) return false;
    final noImage = p.imageUrl == null || p.imageUrl!.isEmpty;
    final placeholderTitle =
        p.title.isEmpty || p.title == 'Məhsul' || p.title == 'Məhsul ';
    return noImage || placeholderTitle;
  }

  Future<TarzProductPreview?> _fetchProductPreview(String id) async {
    try {
      final body = await _client.get('/products/$id');
      final raw = body['data'] ?? body['product'] ?? body;
      if (raw is! Map<String, dynamic>) return null;
      final preview = ProductMapper.fromJson(raw);
      return preview.id.isEmpty ? null : preview;
    } catch (_) {
      return null;
    }
  }

  void dispose() => _client.dispose();
}
