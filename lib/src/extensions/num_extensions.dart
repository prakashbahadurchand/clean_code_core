import 'package:flutter/widgets.dart';

/// Ergonomic layout, border-radius, duration, and compact-number helpers on [num].
extension NumLayoutX on num {
  /// Returns a [SizedBox] with [height] set to `toDouble()`.
  SizedBox get height => SizedBox(height: toDouble());

  /// Returns a [SizedBox] with [width] set to `toDouble()`.
  SizedBox get width => SizedBox(width: toDouble());

  /// Returns a square [SizedBox] with both width and height set to `toDouble()`.
  SizedBox get size => SizedBox(width: toDouble(), height: toDouble());

  /// Returns a [SliverToBoxAdapter] with vertical spacing.
  SliverToBoxAdapter get sliverHeight =>
      SliverToBoxAdapter(child: SizedBox(height: toDouble()));

  /// Returns a [SliverToBoxAdapter] with horizontal spacing.
  SliverToBoxAdapter get sliverWidth =>
      SliverToBoxAdapter(child: SizedBox(width: toDouble()));

  EdgeInsets get padAll => EdgeInsets.all(toDouble());
  EdgeInsets get padHorizontal => EdgeInsets.symmetric(horizontal: toDouble());
  EdgeInsets get padVertical => EdgeInsets.symmetric(vertical: toDouble());
  EdgeInsets get padTop => EdgeInsets.only(top: toDouble());
  EdgeInsets get padBottom => EdgeInsets.only(bottom: toDouble());
  EdgeInsets get padLeft => EdgeInsets.only(left: toDouble());
  EdgeInsets get padRight => EdgeInsets.only(right: toDouble());

  Radius get radius => Radius.circular(toDouble());
  BorderRadius get borderRadius => BorderRadius.circular(toDouble());
  BorderRadius get topBorderRadius =>
      BorderRadius.vertical(top: Radius.circular(toDouble()));
  BorderRadius get bottomBorderRadius =>
      BorderRadius.vertical(bottom: Radius.circular(toDouble()));

  Duration get ms => Duration(milliseconds: round());
  Duration get seconds => Duration(seconds: round());
  Duration get minutes => Duration(minutes: round());

  /// Compact counter formatting: `1250` -> `"1.2K"`, `3400000` -> `"3.4M"`.
  String get compact {
    final absVal = abs();
    final sign = this < 0 ? '-' : '';
    if (absVal >= 1000000000) {
      return '$sign${(absVal / 1000000000).toStringAsFixed(1)}B';
    }
    if (absVal >= 1000000) {
      return '$sign${(absVal / 1000000).toStringAsFixed(1)}M';
    }
    if (absVal >= 1000) {
      return '$sign${(absVal / 1000).toStringAsFixed(1)}K';
    }
    return toString();
  }
}

/// Symmetric padding and box helpers on a `(horizontal, vertical)` [num] record.
extension NumPairLayoutX on (num, num) {
  EdgeInsets get padSymmetric =>
      EdgeInsets.symmetric(horizontal: $1.toDouble(), vertical: $2.toDouble());

  SizedBox get box => SizedBox(width: $1.toDouble(), height: $2.toDouble());
}
