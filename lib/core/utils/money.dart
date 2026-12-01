import 'package:equatable/equatable.dart';

/// Immutable integer minor-unit (piastre / cent) money representation.
///
/// Eliminates IEEE-754 floating-point drift across all ERP financial
/// calculations (sales, COGS, refunds, restocking fees, and inventory value).
class Money extends Equatable implements Comparable<Money> {
  /// Value in minor currency units (e.g. 100 = 1.00 EGP).
  final int minorUnits;

  /// ISO-4217 currency code (configurable per store).
  final String currencyCode;

  /// Number of minor-unit decimal places (default 2 -> 100 minor units = 1 major).
  static const int defaultScale = 100;

  const Money(this.minorUnits, {this.currencyCode = 'EGP'});

  static const Money zero = Money(0);

  /// Converts a major-unit numeric value (e.g. 220.50) to exact minor units
  /// using half-up rounding.
  factory Money.fromMajor(num amount, {String currencyCode = 'EGP'}) {
    final scaled = (amount * defaultScale).round();
    return Money(scaled, currencyCode: currencyCode);
  }

  /// Parses dynamic JSON/Firestore values safely into [Money].
  factory Money.fromDynamic(dynamic value, {String currencyCode = 'EGP'}) {
    if (value == null) return Money(0, currencyCode: currencyCode);
    if (value is Money) return value;
    if (value is num) return Money.fromMajor(value, currencyCode: currencyCode);
    final parsed = double.tryParse(value.toString().trim()) ?? 0.0;
    return Money.fromMajor(parsed, currencyCode: currencyCode);
  }

  /// Major-unit decimal value for UI display or legacy serialization.
  double get majorUnits => minorUnits / defaultScale;

  bool get isZero => minorUnits == 0;
  bool get isPositive => minorUnits > 0;
  bool get isNegative => minorUnits < 0;

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(minorUnits + other.minorUnits, currencyCode: currencyCode);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(minorUnits - other.minorUnits, currencyCode: currencyCode);
  }

  Money operator -() => Money(-minorUnits, currencyCode: currencyCode);

  /// Multiplies by an integer quantity without floating-point error.
  Money multiplyInt(int quantity) =>
      Money(minorUnits * quantity, currencyCode: currencyCode);

  /// Multiplies by a decimal rate (e.g. gateway fee 0.025) with half-up rounding.
  Money multiplyRate(double rate) =>
      Money((minorUnits * rate).round(), currencyCode: currencyCode);

  /// Clamps between [min] and [max].
  Money clampMoney(Money min, Money max) {
    _assertSameCurrency(min);
    _assertSameCurrency(max);
    return Money(
      minorUnits.clamp(min.minorUnits, max.minorUnits),
      currencyCode: currencyCode,
    );
  }

  void _assertSameCurrency(Money other) {
    if (currencyCode != other.currencyCode) {
      throw ArgumentError(
        'Currency mismatch: cannot combine $currencyCode with ${other.currencyCode}',
      );
    }
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  @override
  List<Object?> get props => [minorUnits, currencyCode];

  @override
  String toString() => '${majorUnits.toStringAsFixed(2)} $currencyCode';
}
