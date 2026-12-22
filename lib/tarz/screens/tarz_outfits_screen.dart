import 'package:flutter/material.dart';

import '../../routes/app_routes.dart';
import '../../services/api_exception.dart';
import '../../services/auth_service.dart';
import '../models/tarz_outfit.dart';
import '../models/tarz_product_preview.dart';
import '../outfits/tarz_outfits_controller.dart';
import '../theme/tarz_breakpoints.dart';
import '../theme/tarz_colors.dart';
import '../utils/tarz_image_cache.dart';
import '../widgets/cart/tarz_checkout_sheet.dart';
import '../widgets/tarz_flash_message.dart';

/// Kombinlərim — `GET /outfits/me`, `GET /outfits/ai-usage`, `POST /outfits/:id/generate-ai-image`.
class TarzOutfitsScreen extends StatefulWidget {
  const TarzOutfitsScreen({super.key});

  @override
  State<TarzOutfitsScreen> createState() => _TarzOutfitsScreenState();
}

class _TarzOutfitsScreenState extends State<TarzOutfitsScreen> {
  final _outfits = TarzOutfitsController.instance;
  final _auth = AuthService();
  final Set<String> _generatingAiImages = {};
  final Set<String> _deletingOutfits = {};
  bool _checkingAuth = true;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    _outfits.addListener(_onChanged);
    _bootstrap();
  }

  @override
  void dispose() {
    _outfits.removeListener(_onChanged);
    _auth.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _bootstrap() async {
    final loggedIn = await _auth.isLoggedIn();
    if (!mounted) return;
    setState(() {
      _loggedIn = loggedIn;
      _checkingAuth = false;
    });
    if (loggedIn) {
      await _outfits.reload();
    }
  }

  Future<void> _promptLogin() async {
    final action = await showTarzAuthRequiredDialog(
      context,
      message: 'Kombinlərinizə baxmaq üçün daxil olun.',
    );
    if (!mounted || action == null) return;
    if (action == TarzAuthPromptAction.login) {
      await Navigator.of(context).pushNamed(AppRoutes.login);
    } else {
      await Navigator.of(context).pushNamed(AppRoutes.register);
    }
    if (!mounted) return;
    await _bootstrap();
  }

  void _openProduct(TarzProductPreview product) {
    Navigator.of(context).pushNamed(
      AppRoutes.productDetails,
      arguments: ProductDetailsArgs(product: product),
    );
  }

  Future<void> _openAiOutfitBuilder() async {
    final saved = await Navigator.of(context).pushNamed(
      AppRoutes.aiOutfitGenerate,
    );
    if (!mounted) return;
    if (saved == true && _loggedIn) {
      await _outfits.reload();
    }
  }

  Future<void> _confirmDeleteOutfit(TarzSavedOutfit outfit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kombini sil'),
        content: Text(
          '«${outfit.title}» kombinini silmək istəyirsiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Ləğv et'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _deleteOutfit(outfit);
  }

  Future<void> _deleteOutfit(TarzSavedOutfit outfit) async {
    if (_deletingOutfits.contains(outfit.id)) return;
    setState(() => _deletingOutfits.add(outfit.id));
    try {
      await _outfits.deleteOutfit(outfit);
      if (!mounted) return;
      TarzFlashMessage.show(context, 'Kombin silindi');
    } on ApiException catch (e) {
      if (!mounted) return;
      TarzFlashMessage.show(context, e.message);
    } catch (_) {
      if (!mounted) return;
      TarzFlashMessage.show(context, 'Kombin silinmədi');
    } finally {
      if (mounted) {
        setState(() => _deletingOutfits.remove(outfit.id));
      }
    }
  }

  Future<void> _generateAiImage(TarzSavedOutfit outfit) async {
    if (_generatingAiImages.contains(outfit.id) ||
        _outfits.isGenerating(outfit.id)) {
      return;
    }

    // 1. AI hüquq və limitini yoxla
    final usage = _outfits.aiUsage;
    if (usage != null) {
      if (!usage.enabled) {
        TarzFlashMessage.show(context, 'AI Obraz Generator hazırda aktiv deyil.');
        return;
      }
      if (usage.remaining <= 0) {
        TarzFlashMessage.show(context, 'AI generasiya limitiniz bitib.');
        return;
      }
    } else if (!_outfits.isLoadingUsage && _outfits.usageError != null) {
      TarzFlashMessage.show(
        context,
        'Limit yoxlanıla bilmədi. Zəhmət olmasa yenidən cəhd edin.',
      );
      await _outfits.fetchAiUsage(force: true);
      return;
    }

    // 2. Müştəri tərəfi yoxlama: ən azı 3 şəkilli məhsul
    final validImagesCount = outfit.validProductsWithImagesCount;
    if (validImagesCount < 3) {
      TarzFlashMessage.show(
        context,
        'Kombin üçün ən azı 3 şəkilli məhsul tələb olunur.',
      );
      return;
    }

    setState(() => _generatingAiImages.add(outfit.id));
    try {
      await _outfits.generateAiImage(outfit);
      if (!mounted) return;
      TarzFlashMessage.show(context, 'AI obraz yaradıldı');
    } on ApiException catch (e) {
      if (!mounted) return;
      final msg = e.message.trim();
      final isTimeout = msg.toLowerCase().contains('vaxtı bitdi') ||
          msg.toLowerCase().contains('timeout') ||
          msg.toLowerCase().contains('server cavab vermədi');

      if (isTimeout) {
        TarzFlashMessage.show(
          context,
          'Server cavab vermədi. AI obrazın statusu yoxlanılır...',
        );
        // Timeout olduqda POST təkrar göndərilmir, vəziyyət GET /outfits/me ilə uzlaşdırılır
        final reconciled = await _outfits.reconcileAfterTimeout(outfit);
        if (!mounted) return;
        if (reconciled.isCompleted) {
          TarzFlashMessage.show(context, 'AI obraz hazırdır');
        }
      } else {
        TarzFlashMessage.show(context, e.message);
      }
    } catch (_) {
      if (!mounted) return;
      TarzFlashMessage.show(context, 'AI obraz yaradılmadı');
    } finally {
      if (mounted) {
        setState(() => _generatingAiImages.remove(outfit.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = TarzBreakpoints.contentMaxWidth(constraints.maxWidth);
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxW),
            child: RefreshIndicator(
              onRefresh: () async {
                if (!_loggedIn) {
                  await _promptLogin();
                  return;
                }
                await _outfits.reload();
              },
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                      child: Text(
                        'Kombinlərim',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: context.tarzColors.ink,
                        ),
                      ),
                    ),
                  ),
                  if (_loggedIn && !_checkingAuth)
                    SliverToBoxAdapter(
                      child: _AiUsageCard(
                        usage: _outfits.aiUsage,
                        loading: _outfits.isLoadingUsage,
                        error: _outfits.usageError,
                        onRetry: () => _outfits.fetchAiUsage(force: true),
                      ),
                    ),
                  if (_checkingAuth || (_loggedIn && _outfits.isLoading))
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else if (!_loggedIn)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(
                        title: 'Daxil olun',
                        subtitle:
                            'Saxladığınız kombinləri görmək üçün hesabınıza daxil olun.',
                        actionLabel: 'Daxil ol',
                        onAction: _promptLogin,
                      ),
                    )
                  else if (_outfits.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(
                        title: 'Kombinlərim',
                        subtitle:
                            'Məhsul səhifəsində «Kombinlərimə əlavə et» ilə buraya əlavə edin.',
                        actionLabel: 'AI kombini generasiya et',
                        onAction: _openAiOutfitBuilder,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      sliver: SliverList.separated(
                        itemCount: _outfits.outfits.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final outfit = _outfits.outfits[index];
                          return _SavedOutfitCard(
                            outfit: outfit,
                            usage: _outfits.aiUsage,
                            loadingUsage: _outfits.isLoadingUsage,
                            usageError: _outfits.usageError,
                            onProductTap: _openProduct,
                            deleting: _deletingOutfits.contains(outfit.id),
                            onDelete: () => _confirmDeleteOutfit(outfit),
                            generatingAiImage:
                                _generatingAiImages.contains(outfit.id) ||
                                    _outfits.isGenerating(outfit.id),
                            onGenerateAiImage: () => _generateAiImage(outfit),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.checkroom_outlined,
            size: 56,
            color: c.inkMuted.withValues(alpha: 0.35),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: c.inkMuted.withValues(alpha: 0.9),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: c.primaryButtonBg,
                foregroundColor: c.primaryButtonFg,
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// AI hüququ və limitlərin göstərilməsi bloku.
class _AiUsageCard extends StatelessWidget {
  const _AiUsageCard({
    required this.usage,
    required this.loading,
    this.error,
    this.onRetry,
  });

  final TarzAiUsage? usage;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    if (loading && usage == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.divider),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Text(
                  'AI istifadə limiti yüklənir...',
                  style: TextStyle(fontSize: 13, color: c.inkMuted),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (error != null && usage == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.divider),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: Colors.orange,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    error!,
                    style: TextStyle(fontSize: 12, color: c.ink),
                  ),
                ),
                if (onRetry != null)
                  TextButton(
                    onPressed: onRetry,
                    child: const Text('Yenidən yoxla',
                        style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    if (usage == null) return const SizedBox.shrink();

    final limitLabel = usage!.isDaily ? 'Günlük limit' : 'Həftəlik limit';
    final isDisabled = !usage!.enabled;
    final isExhausted = usage!.remaining <= 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDisabled || isExhausted
                ? const Color(0xFFFFD54F)
                : c.divider,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 18,
                    color: Color(0xFF4A68FF),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'AI Obraz Generator',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isDisabled || isExhausted
                          ? const Color(0xFFE65100)
                              .withValues(alpha: c.isDark ? 0.2 : 0.1)
                          : const Color(0xFF2E7D32)
                              .withValues(alpha: c.isDark ? 0.22 : 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Qalan: ${usage!.remaining}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDisabled || isExhausted
                            ? (c.isDark
                                ? const Color(0xFFFFB74D)
                                : const Color(0xFFE65100))
                            : (c.isDark
                                ? const Color(0xFF81C784)
                                : const Color(0xFF2E7D32)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$limitLabel: ${usage!.limitCount}',
                      style: TextStyle(
                        fontSize: 12,
                        color: c.inkMuted.withValues(alpha: 0.95),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'İstifadə olunub: ${usage!.usedCount}',
                      style: TextStyle(
                        fontSize: 12,
                        color: c.inkMuted.withValues(alpha: 0.95),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Qalan AI hüququ: ${usage!.remaining}',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                  ),
                ],
              ),
              if (isDisabled) ...[
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        size: 14, color: Color(0xFFD32F2F)),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'AI Obraz Generator hazırda aktiv deyil.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFD32F2F),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else if (isExhausted) ...[
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 14, color: Color(0xFFE65100)),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'AI generasiya limitiniz bitib.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE65100),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SavedOutfitCard extends StatelessWidget {
  const _SavedOutfitCard({
    required this.outfit,
    this.usage,
    this.loadingUsage = false,
    this.usageError,
    this.deleting = false,
    this.generatingAiImage = false,
    this.onDelete,
    this.onProductTap,
    this.onGenerateAiImage,
  });

  final TarzSavedOutfit outfit;
  final TarzAiUsage? usage;
  final bool loadingUsage;
  final String? usageError;
  final bool deleting;
  final bool generatingAiImage;
  final VoidCallback? onDelete;
  final ValueChanged<TarzProductPreview>? onProductTap;
  final VoidCallback? onGenerateAiImage;

  bool get _canGenerate {
    if (generatingAiImage || outfit.isGenerating) return false;
    if (usage != null) {
      if (!usage!.enabled || usage!.remaining <= 0) return false;
    } else if (!loadingUsage && usageError != null) {
      return false;
    }
    return true;
  }

  String get _buttonLabel {
    if (generatingAiImage || outfit.isGenerating) {
      return 'AI obraz yaradılır...';
    }
    if (outfit.isCompleted) {
      return 'AI obrazı yenidən yarat';
    }
    if (outfit.isFailed) {
      return 'Yenidən cəhd et';
    }
    return 'AI obraz yarat';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    final products = outfit.items.map((e) => e.product).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                outfit.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: deleting ? null : onDelete,
              icon: deleting
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.red.shade700,
                      ),
                    )
                  : Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: Colors.red.shade700,
                    ),
              label: Text(
                'Sil',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.red.shade700,
                ),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.divider),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (products.isNotEmpty)
                  SizedBox(
                    height: 118,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: products.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final product = products[i];
                        final url = product.imageUrl;
                        final cache = TarzImageCache.px(context, 96);
                        return GestureDetector(
                          onTap: onProductTap == null
                              ? null
                              : () => onProductTap!(product),
                          child: SizedBox(
                            width: 80,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: url == null || url.isEmpty
                                        ? ColoredBox(
                                            color: c.fieldBg,
                                            child: Icon(
                                              Icons.checkroom_outlined,
                                              color: c.inkMuted
                                                  .withValues(alpha: 0.4),
                                            ),
                                          )
                                        : Image.network(
                                            url,
                                            fit: BoxFit.cover,
                                            cacheWidth: cache,
                                            cacheHeight: cache,
                                            errorBuilder: (_, __, ___) =>
                                                ColoredBox(
                                              color: c.fieldBg,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  product.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: c.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  )
                else
                  Text(
                    '${outfit.items.length} məhsul',
                    style: TextStyle(
                      fontSize: 13,
                      color: c.inkMuted.withValues(alpha: 0.9),
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  '${outfit.items.length} məhsul',
                  style: TextStyle(
                    fontSize: 12,
                    color: c.inkMuted.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 12),
                if (outfit.hasAiImage) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AspectRatio(
                      aspectRatio: 4 / 5,
                      child: Image.network(
                        outfit.aiImageUrl!,
                        fit: BoxFit.cover,
                        cacheWidth: TarzImageCache.px(context, 360),
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return ColoredBox(
                            color: c.fieldBg,
                            child: const Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) => ColoredBox(
                          color: c.fieldBg,
                          child: Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: c.inkMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                SizedBox(
                  height: 46,
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _canGenerate ? onGenerateAiImage : null,
                    icon: generatingAiImage || outfit.isGenerating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: Text(
                      _buttonLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.ink,
                      side: BorderSide(color: c.ink, width: 1.1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                if (usage != null && !usage!.enabled) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'AI Obraz Generator hazırda aktiv deyil.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFD32F2F),
                    ),
                  ),
                ] else if (usage != null && usage!.remaining <= 0) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'AI generasiya limitiniz bitib.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE65100),
                    ),
                  ),
                ] else if (outfit.validProductsWithImagesCount < 3) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Kombin üçün ən azı 3 şəkilli məhsul tələb olunur.',
                    style: TextStyle(
                      fontSize: 12,
                      color: c.inkMuted,
                    ),
                  ),
                ],
                if (outfit.aiImageStatus != null &&
                    outfit.aiImageStatus!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'AI status: ${_aiStatusLabel(outfit.aiImageStatus!)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: c.inkMuted.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _aiStatusLabel(String raw) {
    final value = raw.toLowerCase().trim();
    if (value == 'completed') return 'hazırdır';
    if (value == 'generating' || value == 'pending' || value == 'processing') {
      return 'hazırlanır';
    }
    if (value == 'failed' || value == 'error') return 'alınmadı';
    if (value == 'none') return 'yaradılmayıb';
    return raw;
  }
}
