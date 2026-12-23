import 'package:flutter/material.dart';

/// Mobile/tablet breakpoints used throughout the public app.
extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  bool get isCompactMobile => screenWidth < 360;
  bool get isStandardMobile => screenWidth >= 360 && screenWidth < 600;
  bool get isTablet => screenWidth >= 600;

  /// Selects a value once, keeping responsive sizing at the call site small.
  T responsiveValue<T>({
    required T compactMobile,
    required T standardMobile,
    required T tablet,
  }) {
    if (isCompactMobile) return compactMobile;
    if (isStandardMobile) return standardMobile;
    return tablet;
  }
}

typedef ResponsiveViewBuilder = Widget Function(BuildContext context);

/// Splits mobile and tablet layouts, with a scroll-safe mobile surface.
class MobileTabletLayout extends StatelessWidget {
  final ResponsiveViewBuilder mobileView;
  final ResponsiveViewBuilder tabletView;
  final bool protectMobileOverflow;

  const MobileTabletLayout({
    super.key,
    required this.mobileView,
    required this.tabletView,
    this.protectMobileOverflow = true,
  });

  @override
  Widget build(BuildContext context) {
    if (context.isTablet) return tabletView(context);

    final view = mobileView(context);
    if (!protectMobileOverflow) return view;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.symmetric(
          horizontal: context.responsiveValue(
            compactMobile: 12,
            standardMobile: 16,
            tablet: 24,
          ),
          vertical: 12,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: view,
        ),
      ),
    );
  }
}