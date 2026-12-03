import 'package:flutter/foundation.dart';

import '../../services/api_exception.dart';
import '../data/outfit_service.dart';
import '../models/tarz_outfit.dart';

/// Kombinlərim — `GET /outfits/me` + `POST /outfits` + `GET /outfits/ai-usage` + `POST /outfits/:id/generate-ai-image`.
class TarzOutfitsController extends ChangeNotifier {
  TarzOutfitsController._();

  static final TarzOutfitsController instance = TarzOutfitsController._();

  final OutfitService _service = OutfitService();

  final List<TarzSavedOutfit> _outfits = [];
  final Set<String> _inFlightGenerations = {};
  TarzAiUsage? _aiUsage;
  bool _loadingUsage = false;
  String? _usageError;
  bool _initialized = false;
  bool _loading = false;
  bool _saving = false;

  List<TarzSavedOutfit> get outfits => List.unmodifiable(_outfits);
  TarzAiUsage? get aiUsage => _aiUsage;
  bool get isLoadingUsage => _loadingUsage;
  String? get usageError => _usageError;
  bool get isLoading => _loading;
  bool get isSaving => _saving;
  bool get isEmpty => _outfits.isEmpty;

  bool isGenerating(String outfitId) => _inFlightGenerations.contains(outfitId);

  Future<void> ensureLoaded() async {
    if (_initialized) return;
    await reload();
  }

  Future<void> reload() async {
    _loading = true;
    notifyListeners();
    try {
      final remote = await _service.fetchMyOutfits();
      _outfits
        ..clear()
        ..addAll(remote);
      _initialized = true;
      // Həmçinin cari AI istifadə limitini yenilə
      await fetchAiUsage(force: true);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// `GET /outfits/ai-usage` — istifadə limiti və qalan hüquq.
  Future<void> fetchAiUsage({bool force = false}) async {
    if (_loadingUsage && !force) return;
    _loadingUsage = true;
    _usageError = null;
    notifyListeners();
    try {
      final usage = await _service.fetchAiUsage();
      _aiUsage = usage;
      _usageError = null;
    } on ApiException catch (e) {
      _usageError = e.message;
      if (e.statusCode == 403) {
        _aiUsage = _aiUsage?.copyWith(enabled: false);
      }
    } catch (_) {
      _usageError = 'AI limit məlumatı yüklənmədi';
    } finally {
      _loadingUsage = false;
      notifyListeners();
    }
  }

  Future<TarzSavedOutfit> saveGenerated(
    TarzGeneratedOutfit outfit, {
    String? name,
  }) async {
    _saving = true;
    notifyListeners();
    try {
      final saved = await _service.saveOutfit(outfit, name: name);
      if (saved != null) {
        _outfits.removeWhere((o) => o.id == saved.id);
        _outfits.insert(0, saved);
        notifyListeners();
        return saved;
      }
      await reload();
      if (_outfits.isNotEmpty) return _outfits.first;
      throw StateError('Kombin saxlanılmadı');
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<void> deleteOutfit(TarzSavedOutfit outfit) async {
    await _service.deleteOutfit(outfit.id);
    _outfits.removeWhere((o) => o.id == outfit.id);
    notifyListeners();
  }

  /// `POST /outfits/:outfitId/generate-ai-image`
  Future<TarzSavedOutfit> generateAiImage(TarzSavedOutfit outfit) async {
    if (_inFlightGenerations.contains(outfit.id)) {
      throw const ApiException('Bu kombin üçün AI obraz yaradılması artıq icra olunur');
    }

    _inFlightGenerations.add(outfit.id);
    notifyListeners();
    try {
      final result = await _service.generateAiImage(outfit);
      final updated = result.outfit;
      final index = _outfits.indexWhere((o) => o.id == outfit.id);
      if (index >= 0) {
        _outfits[index] = updated;
      } else {
        _outfits.insert(0, updated);
      }

      // Cavabdan qayıdan limit və qalan sayı yenilə
      if (result.remaining != null && _aiUsage != null) {
        final newRemaining = result.remaining!;
        final limit = result.limitCount ?? _aiUsage!.limitCount;
        _aiUsage = _aiUsage!.copyWith(
          remaining: newRemaining,
          limitCount: limit,
          usedCount: (limit - newRemaining).clamp(0, limit),
        );
      }
      notifyListeners();

      // Tam backend sinxronizasiyası üçün arxa planda yenilə
      fetchAiUsage(force: true).ignore();
      return updated;
    } on ApiException catch (e) {
      if (e.statusCode == 403) {
        _aiUsage = _aiUsage?.copyWith(enabled: false);
        fetchAiUsage(force: true).ignore();
      } else if (e.statusCode == 429) {
        if (e.data != null && e.data!['remaining'] != null) {
          final rem = (e.data!['remaining'] as num?)?.toInt() ?? 0;
          final lim = (e.data!['limitCount'] as num?)?.toInt() ?? _aiUsage?.limitCount ?? 0;
          _aiUsage = _aiUsage?.copyWith(remaining: rem, limitCount: lim);
        } else {
          _aiUsage = _aiUsage?.copyWith(remaining: 0);
        }
        notifyListeners();
      }
      rethrow;
    } finally {
      _inFlightGenerations.remove(outfit.id);
      notifyListeners();
    }
  }

  /// Timeout/şəbəkə xətası baş verdikdə POST-u təkrarlamadan vəziyyəti sinxronlaşdır
  Future<TarzSavedOutfit> reconcileAfterTimeout(TarzSavedOutfit outfit) async {
    try {
      await reload();
      final index = _outfits.indexWhere((o) => o.id == outfit.id);
      if (index >= 0) {
        return _outfits[index];
      }
    } catch (_) {}
    return outfit;
  }
}
