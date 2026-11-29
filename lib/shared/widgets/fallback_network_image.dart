import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

/// Gambar jaringan yang mencoba [urls] berurutan; semua gagal = [fallback].
/// Untuk artwork misi lama yang nama filenya tidak konsisten.
class FallbackNetworkImage extends StatefulWidget {
  const FallbackNetworkImage({
    super.key,
    required this.urls,
    required this.fallback,
    this.fit = BoxFit.cover,
  });

  final List<String> urls;
  final Widget fallback;
  final BoxFit fit;

  @override
  State<FallbackNetworkImage> createState() => _FallbackNetworkImageState();
}

class _FallbackNetworkImageState extends State<FallbackNetworkImage> {
  int _i = 0;

  @override
  void didUpdateWidget(FallbackNetworkImage old) {
    super.didUpdateWidget(old);
    if (old.urls.join() != widget.urls.join()) _i = 0;
  }

  @override
  Widget build(BuildContext context) {
    if (_i >= widget.urls.length) return widget.fallback;
    return CachedNetworkImage(
      key: ValueKey(widget.urls[_i]),
      imageUrl: widget.urls[_i],
      fit: widget.fit,
      placeholder: (_, __) => widget.fallback,
      errorWidget: (_, __, ___) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _i++);
        });
        return widget.fallback;
      },
    );
  }
}
