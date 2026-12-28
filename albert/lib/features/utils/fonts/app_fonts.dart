import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:flutter/material.dart';

enum TextSize {
  small,
  normal,
  large;

  double get scale {
    switch (this) {
      case TextSize.small:
        return 0.8;
      case TextSize.normal:
        return 1.0;
      case TextSize.large:
        return 1.2;
    }
  }
}

class TextSizeManager {
  static TextSize _currentSize = TextSize.normal;

  static TextSize get currentSize => _currentSize;

  static void setSize(TextSize size) {
    _currentSize = size;
  }
}

List<FontFeature>? _resolveFontFeatures({
  required bool tabular,
  List<FontFeature>? existing,
}) {
  if (!tabular) return existing;
  return <FontFeature>[
    ...?existing,
    const FontFeature.tabularFigures(),
  ];
}

TextStyle _displayStyle({
  Color? color,
  bool tabular = false,
  double? height,
  List<FontFeature>? existingFeatures,
}) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 28 * TextSizeManager.currentSize.scale,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      height: height ?? 1.15,
      color: color,
      fontFeatures: _resolveFontFeatures(
        tabular: tabular,
        existing: existingFeatures,
      ),
    );

TextStyle _headlineStyle({
  Color? color,
  bool tabular = false,
  double? height,
  List<FontFeature>? existingFeatures,
}) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 22 * TextSizeManager.currentSize.scale,
      fontWeight: FontWeight.bold,
      height: height ?? 1.22,
      color: color,
      fontFeatures: _resolveFontFeatures(
        tabular: tabular,
        existing: existingFeatures,
      ),
    );

TextStyle _subtitle1Style({
  Color? color,
  bool tabular = false,
  double? height,
  List<FontFeature>? existingFeatures,
}) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 18 * TextSizeManager.currentSize.scale,
      fontWeight: FontWeight.w600,
      height: height ?? 1.28,
      color: color,
      fontFeatures: _resolveFontFeatures(
        tabular: tabular,
        existing: existingFeatures,
      ),
    );

TextStyle _subtitle2Style({
  Color? color,
  bool tabular = false,
  double? height,
  List<FontFeature>? existingFeatures,
}) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 16 * TextSizeManager.currentSize.scale,
      fontWeight: FontWeight.w500,
      height: height ?? 1.38,
      color: color,
      fontFeatures: _resolveFontFeatures(
        tabular: tabular,
        existing: existingFeatures,
      ),
    );

TextStyle _body1Style({
  Color? color,
  bool tabular = false,
  double? height,
  List<FontFeature>? existingFeatures,
}) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 15 * TextSizeManager.currentSize.scale,
      fontWeight: FontWeight.normal,
      height: height ?? 1.38,
      color: color,
      fontFeatures: _resolveFontFeatures(
        tabular: tabular,
        existing: existingFeatures,
      ),
    );

TextStyle _body1BoldStyle({
  Color? color,
  bool tabular = false,
  double? height,
  List<FontFeature>? existingFeatures,
}) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 15 * TextSizeManager.currentSize.scale,
      fontWeight: FontWeight.bold,
      height: height ?? 1.38,
      color: color,
      fontFeatures: _resolveFontFeatures(
        tabular: tabular,
        existing: existingFeatures,
      ),
    );

TextStyle _body2Style({
  Color? color,
  bool tabular = false,
  double? height,
  List<FontFeature>? existingFeatures,
}) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 14 * TextSizeManager.currentSize.scale,
      fontWeight: FontWeight.normal,
      height: height ?? 1.5,
      color: color,
      fontFeatures: _resolveFontFeatures(
        tabular: tabular,
        existing: existingFeatures,
      ),
    );

TextStyle _body2BoldStyle({
  Color? color,
  bool tabular = false,
  double? height,
  List<FontFeature>? existingFeatures,
}) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 14 * TextSizeManager.currentSize.scale,
      fontWeight: FontWeight.bold,
      height: height ?? 1.5,
      color: color,
      fontFeatures: _resolveFontFeatures(
        tabular: tabular,
        existing: existingFeatures,
      ),
    );

TextStyle _captionStyle({
  Color? color,
  Color? existingColor,
  bool tabular = false,
  double? height,
  List<FontFeature>? existingFeatures,
}) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 12 * TextSizeManager.currentSize.scale,
      fontWeight: FontWeight.normal,
      height: height ?? 1.35,
      color: color ?? existingColor ?? AppColors.neutral60,
      fontFeatures: _resolveFontFeatures(
        tabular: tabular,
        existing: existingFeatures,
      ),
    );

TextStyle _captionBoldStyle({
  Color? color,
  bool tabular = false,
  double? height,
  List<FontFeature>? existingFeatures,
}) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 12 * TextSizeManager.currentSize.scale,
      fontWeight: FontWeight.bold,
      height: height ?? 1.35,
      color: color,
      fontFeatures: _resolveFontFeatures(
        tabular: tabular,
        existing: existingFeatures,
      ),
    );

TextStyle _overlineStyle({
  Color? color,
  Color? existingColor,
  bool tabular = false,
  double? height,
  List<FontFeature>? existingFeatures,
}) =>
    TextStyle(
      fontFamily: 'Montserrat',
      fontSize: 12 * TextSizeManager.currentSize.scale,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.5,
      height: height ?? 1.35,
      color: color ?? existingColor ?? AppColors.primary100,
      fontFeatures: _resolveFontFeatures(
        tabular: tabular,
        existing: existingFeatures,
      ),
    );

extension AppFonts on Text {
  Text _applyStyle(TextStyle computedStyle) {
    final effectiveStyle =
        style != null ? style!.merge(computedStyle) : computedStyle;
    return Text(
      data ?? '',
      style: effectiveStyle,
      key: key,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
    );
  }

  Text display({
    Color? color,
    bool tabular = false,
    double? height,
  }) =>
      _applyStyle(
        _displayStyle(
          color: color,
          tabular: tabular,
          height: height,
          existingFeatures: style?.fontFeatures,
        ),
      );

  Text headline({
    Color? color,
    bool tabular = false,
    double? height,
  }) =>
      _applyStyle(
        _headlineStyle(
          color: color,
          tabular: tabular,
          height: height,
          existingFeatures: style?.fontFeatures,
        ),
      );

  Text subtitle1({
    Color? color,
    bool tabular = false,
    double? height,
  }) =>
      _applyStyle(
        _subtitle1Style(
          color: color,
          tabular: tabular,
          height: height,
          existingFeatures: style?.fontFeatures,
        ),
      );

  Text subtitle2({
    Color? color,
    bool tabular = false,
    double? height,
  }) =>
      _applyStyle(
        _subtitle2Style(
          color: color,
          tabular: tabular,
          height: height,
          existingFeatures: style?.fontFeatures,
        ),
      );

  Text body1({
    Color? color,
    bool tabular = false,
    double? height,
  }) =>
      _applyStyle(
        _body1Style(
          color: color,
          tabular: tabular,
          height: height,
          existingFeatures: style?.fontFeatures,
        ),
      );

  Text body1Bold({
    Color? color,
    bool tabular = false,
    double? height,
  }) =>
      _applyStyle(
        _body1BoldStyle(
          color: color,
          tabular: tabular,
          height: height,
          existingFeatures: style?.fontFeatures,
        ),
      );

  Text body2({
    Color? color,
    bool tabular = false,
    double? height,
  }) =>
      _applyStyle(
        _body2Style(
          color: color,
          tabular: tabular,
          height: height,
          existingFeatures: style?.fontFeatures,
        ),
      );

  Text body2Bold({
    Color? color,
    bool tabular = false,
    double? height,
  }) =>
      _applyStyle(
        _body2BoldStyle(
          color: color,
          tabular: tabular,
          height: height,
          existingFeatures: style?.fontFeatures,
        ),
      );

  Text caption({
    Color? color,
    bool tabular = false,
    double? height,
  }) =>
      _applyStyle(
        _captionStyle(
          color: color,
          existingColor: style?.color,
          tabular: tabular,
          height: height,
          existingFeatures: style?.fontFeatures,
        ),
      );

  Text captionBold({
    Color? color,
    bool tabular = false,
    double? height,
  }) =>
      _applyStyle(
        _captionBoldStyle(
          color: color,
          tabular: tabular,
          height: height,
          existingFeatures: style?.fontFeatures,
        ),
      );

  Text overline({
    Color? color,
    bool tabular = false,
    double? height,
  }) =>
      _applyStyle(
        _overlineStyle(
          color: color,
          existingColor: style?.color,
          tabular: tabular,
          height: height,
          existingFeatures: style?.fontFeatures,
        ),
      );
}
